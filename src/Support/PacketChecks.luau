local Env = require("@finalUNC/Core/Env")
local PacketRecorder = require("@finalUNC/Support/PacketRecorder")
local Proof = require("@finalUNC/Support/Proof")
local RakNet = require("@finalUNC/Support/RakNet")
local Reflection = require("@finalUNC/Support/Reflection")
local Types = require("@finalUNC/Types")

local PacketChecks = {}

local function Hooks(Test: Types.Test, Direction: string, Amount: number): ...any
    local Recorders: { any } = {}

    RakNet.Traffic(Test, Direction)

    for Position = 1, Amount do
        Recorders[Position] = RakNet.Listen(Test, Direction)
    end

    for _, v: any in Recorders do
        if not Test:Until(function()
            return v.Count > 0
        end, 5) then
            Test:Skip("a new callback got no packet in 5 seconds, so there is nothing to compare")
        end
    end

    return table.unpack(Recorders)
end

function PacketChecks.Hook(Test: Types.Test, Direction: string): any
    return (Hooks(Test, Direction, 1))
end

function PacketChecks.Remove(Test: Types.Test, Recorder: any): ()
    if Recorder.Connection then
        Test:Runs("Disconnect on the connection", Recorder.Undo)
    else
        Test:Runs("the removal of a hook", Test.Target, Recorder.Callback)
    end

    Recorder.IsActive = false
    task.wait(0.1)
end

local function CountUntil(Test: Types.Test, Recorder: any, IsDone: (number) -> boolean): number
    local Before: number = Recorder.Count

    Test:Until(function(): boolean
        return IsDone(Recorder.Count - Before)
    end, 5)

    return Recorder.Count - Before
end

local function RemoveOneOfTwo(Test: Types.Test, Direction: string): any
    local First, Other = Hooks(Test, Direction, 2)

    PacketChecks.Remove(Test, First)

    local Before: number, Facts: { [string]: any } = First.Count, {}

    Facts.Others = CountUntil(Test, Other, function(Count: number): boolean
        return Count > 0 or First.Count > Before
    end)
    task.wait()
    Facts.Late = First.Count - Before
    Facts.HasTraffic = Facts.Others + Facts.Late > 0
        or CountUntil(Test, RakNet.Listen(Test, Direction), function(Count: number): boolean
                return Count > 0
            end)
            > 0
    First.IsActive = true

    local Success: boolean, Problem: any = pcall(First.Do)

    Facts.Problem = not Success and tostring(Problem) or nil
    Facts.Again = Success and CountUntil(Test, First, function(Count: number): boolean
        return Count > 0
    end) or 0

    return Facts
end

local Removals: { [string]: (any) -> any } = {}

for Direction: string in PacketRecorder.Directions do
    for _, Source: string in { "Hook", "Signal" } do
        Removals[`{Source} {Direction}`] = Proof.Shared(function(Test: Types.Test): any
            return RemoveOneOfTwo(Test, Direction)
        end)
    end
end

local function ReadRemoval(Test: Types.Test, Direction: string): any
    return Removals[`{RakNet.SourceOf(Test)} {Direction}`](Test)
end

function PacketChecks.CheckRemoval(Test: Types.Test, Direction: string): ()
    RakNet.Require(Test)

    if RakNet.SourceOf(Test) == "Hook" and not RakNet.IsReady(RakNet.Observe(Test, "Hook")[Direction]) then
        PacketChecks.Remove(Test, RakNet.Listen(Test, Direction))
    end

    local Facts = ReadRemoval(Test, Direction)

    if not Facts.HasTraffic then
        Test:Skip("no other callback got a packet after the removal, so the silence of the old one proves nothing")
    end

    Test:Equal(Facts.Late, 0, "the number of packets that the callback got after the removal")
end

function PacketChecks.CheckOthersStay(Test: Types.Test, Direction: string): ()
    Test:Differs(
        ReadRemoval(Test, Direction).Others,
        0,
        "the number of packets of the other callback after the removal"
    )
end

function PacketChecks.CheckAddAgain(Test: Types.Test, Direction: string): ()
    local Facts = ReadRemoval(Test, Direction)

    if Facts.Problem then
        Test:Fail("a second add of the same callback", "no error", `the error {Facts.Problem}`)
    end

    Test:Differs(Facts.Again, 0, "the number of packets of the callback after it was added again")
end

function PacketChecks.CheckBadCallbacks(Test: Types.Test, Direction: string): ()
    RakNet.Require(Test)

    if not Env.IsCallable(Test.Target) then
        Test:Fail(Test.TargetName, "a function", `a value of type {typeof(Test.Target)}`)
    end

    for _, v: any in { {}, "text", 5 } do
        Test:Rejects(`a {type(v)} as the callback`, function(): ()
            RakNet.AddWrongCallback(Test, Direction, v)
        end)
    end

    Test:Rejects("nil as the callback", Test.Target, nil)
end

function PacketChecks.CheckConnected(Test: Types.Test, Direction: string): ()
    RakNet.Require(Test)

    local Recorder = RakNet.Listen(Test, Direction)

    Test:True(Recorder.Connection.Connected, "Connected after Connect")
    PacketChecks.Remove(Test, Recorder)
    Test:False(Recorder.Connection.Connected, "Connected after Disconnect")
end

function PacketChecks.CheckRights(Test: Types.Test, Direction: string): ()
    Test:Need("checkcaller")

    local Recorder = RakNet.Traffic(Test, Direction)

    Test:True(Recorder.Rights.IsCaller, "the result of checkcaller in the callback")

    if Reflection.CanRead(Recorder.Protected, "ColorMap") then
        Test:True(Recorder.Rights.CanRead, "the callback can read a protected property, as your script can")
    end
end

function PacketChecks.Payload(Test: Types.Test, Sample: any): string
    if Sample.Errors.AsString then
        Test:Fail("the data of the packet", "a string or a buffer", `the error "{Sample.Errors.AsString}"`)
    end

    return Test:Type(Sample.Bytes, "string", "the data of the packet")
end

function PacketChecks.CheckPayload(Test: Types.Test, Direction: string): ()
    for _, v: any in RakNet.Traffic(Test, Direction).Samples do
        Test:Differs(#PacketChecks.Payload(Test, v), 0, "the number of bytes in the packet")
    end
end

function PacketChecks.CheckBuffer(Test: Types.Test, Direction: string): ()
    for _, v: any in RakNet.Traffic(Test, Direction).Samples do
        local Text: string = PacketChecks.Payload(Test, v)

        if v.Errors.AsBuffer then
            Test:Fail("Packet.AsBuffer", "a buffer", `the error "{v.Errors.AsBuffer}"`)
        end

        Test:Type(v.AsBuffer, "buffer", "Packet.AsBuffer")
        Test:Equal(#v.Packed, #Text, "the number of bytes in Packet.AsBuffer")
        Test:True(v.Packed == Text, "Packet.AsBuffer has the same bytes as Packet.AsString")
    end
end

function PacketChecks.CheckSize(Test: Types.Test, Direction: string): ()
    for _, v: any in RakNet.Traffic(Test, Direction).Samples do
        local Length: number = #PacketChecks.Payload(Test, v)

        if v.Truncated == true and Test:Type(v.Size, "number", "Packet.Size") >= Length then
            continue
        end

        Test:Equal(v.Size, Length, "Packet.Size, compared with the length of Packet.AsString")
    end
end

function PacketChecks.CheckPacketId(Test: Types.Test, Direction: string): ()
    local IsMissing: boolean = false

    for _, v: any in RakNet.Traffic(Test, Direction).Samples do
        local First: number? = string.byte(PacketChecks.Payload(Test, v), 1)

        if not First then
            continue
        end

        IsMissing = IsMissing or v.PacketId == nil
        Test:Equal(v.PacketId == nil and First or v.PacketId, First, "Packet.PacketId, compared with the first byte")
    end

    if IsMissing then
        Test:Note("This executor has no Packet.PacketId field. Its docs may leave it out, so this is not a failure")
    end
end

function PacketChecks.CheckArray(Test: Types.Test, Direction: string): ()
    for _, v: any in RakNet.Traffic(Test, Direction).Samples do
        local Text: string = PacketChecks.Payload(Test, v)

        if not v.IsSmall then
            continue
        end

        local Array = Test:Type(v.AsArray, "table", "Packet.AsArray")

        Test:Equal(#Array, #Text, "the number of entries in Packet.AsArray")

        for Position = 1, #Text do
            if Array[Position] ~= string.byte(Text, Position) then
                Test:Fail(`entry {Position} of Packet.AsArray`, "the same byte as in Packet.AsString", "another value")
            end
        end
    end
end

function PacketChecks.NetTraffic(Test: Types.Test, Direction: string): any
    local Recorder = RakNet.Traffic(Test, Direction)

    if string.sub(Test.TargetName, 1, 4) ~= "net." then
        Test:Skip("only the net library of Volt has this member. A RakNetPacket has other fields")
    end

    return Recorder
end

function PacketChecks.Channels(Test: Types.Test): { any }
    local Channels = Test:Has("ChannelId")

    if Channels == nil then
        Test:Fail("the global ChannelId", "the list of channels that net.send and GetChannel use", "nil")
    end

    return Test:Type(Channels:GetEnumItems(), "table", "the result of ChannelId:GetEnumItems")
end

function PacketChecks.CheckChannel(Test: Types.Test, Direction: string): ()
    local Samples: { any } = PacketChecks.NetTraffic(Test, Direction).Samples
    local Channels: { any } = PacketChecks.Channels(Test)

    for _, Sample: any in Samples do
        local IsKnown: boolean = false

        for _, v: any in Channels do
            IsKnown = IsKnown or v == Sample.Channel
        end

        Test:True(IsKnown, "the result of Packet:GetChannel is a value of ChannelId")
    end
end

return PacketChecks
