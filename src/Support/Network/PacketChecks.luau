local Env = require("@finalUNC/Shared/Env")
local PacketRecorder = require("@finalUNC/Support/Network/PacketRecorder")
local Proof = require("@finalUNC/Support/Proof/Proof")
local RakNet = require("@finalUNC/Support/Network/RakNet")
local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")

type Test = Types.Test
type Direction = PacketRecorder.Direction
type Recorder = PacketRecorder.Recorder
type Sample = PacketRecorder.Sample
type Removal = {
    Others: number,
    Late: number,
    Again: number,
    HasTraffic: boolean,
    Problem: string?,
}

local PacketChecks = {}

local function NeedPacket(Test: Test, Recorder: Recorder): ()
    local HasPacket: boolean = Test:Until(function(): boolean
        return Recorder.Count > 0
    end, 5)

    if not HasPacket then
        Test:Skip("a new callback got no packet in 5 seconds, so there is nothing to compare")
    end
end

function PacketChecks.Hook(Test: Test, Direction: Direction): Recorder
    RakNet.Traffic(Test, Direction)

    local Recorder: Recorder = RakNet.Listen(Test, Direction)

    NeedPacket(Test, Recorder)

    return Recorder
end

function PacketChecks.Remove(Test: Test, Recorder: Recorder): ()
    if Recorder.Connection then
        Test:Runs("Disconnect on the connection", Recorder.Undo)
    else
        Test:Runs("the removal of a hook", Test.Target, Recorder.Callback)
    end

    Recorder.IsActive = false
    task.wait(0.1)
end

local function CountUntil(Test: Test, Recorder: Recorder, IsDone: (number) -> boolean): number
    local Before: number = Recorder.Count

    Test:Until(function(): boolean
        return IsDone(Recorder.Count - Before)
    end, 5)

    return Recorder.Count - Before
end

local function IsAny(Count: number): boolean
    return Count > 0
end

local function RemoveOneOfTwo(Test: Test, Direction: Direction): Removal
    local First, Other = PacketChecks.Hook(Test, Direction), RakNet.Listen(Test, Direction)

    NeedPacket(Test, Other)
    PacketChecks.Remove(Test, First)

    local Before: number = First.Count
    local Others: number = CountUntil(Test, Other, function(Count: number): boolean
        return Count > 0 or First.Count > Before
    end)

    task.wait()

    local Late: number = First.Count - Before
    local HasTraffic: boolean = Others + Late > 0 or CountUntil(Test, RakNet.Listen(Test, Direction), IsAny) > 0

    First.IsActive = true

    local Success: boolean, Problem: unknown = pcall(First.Do)

    return {
        Others = Others,
        Late = Late,
        Again = Success and CountUntil(Test, First, IsAny) or 0,
        HasTraffic = HasTraffic,
        Problem = not Success and tostring(Problem) or nil,
    }
end

local Removals: { [string]: (Test: Test) -> Removal } = {}

for Direction: Direction in PacketRecorder.Directions do
    for _, Source: string in { "Hook", "Signal" } do
        Removals[`{Source} {Direction}`] = Proof.Shared(function(Test: Test): Removal
            return RemoveOneOfTwo(Test, Direction)
        end)
    end
end

local function ReadRemoval(Test: Test, Direction: Direction): Removal
    return Removals[`{RakNet.SourceOf(Test)} {Direction}`](Test)
end

function PacketChecks.CheckRemoval(Test: Test, Direction: Direction): ()
    RakNet.Require(Test)

    if RakNet.SourceOf(Test) == "Hook" and not RakNet.HasHookTraffic(Test, Direction) then
        PacketChecks.Remove(Test, RakNet.Listen(Test, Direction))
    end

    local Facts = ReadRemoval(Test, Direction)

    if not Facts.HasTraffic then
        Test:Skip("no other callback got a packet after the removal, so the silence of the old one proves nothing")
    end

    Test:Equal(Facts.Late, 0, "the number of packets that the callback got after the removal")
end

function PacketChecks.CheckOthersStay(Test: Test, Direction: Direction): ()
    Test:Differs(
        ReadRemoval(Test, Direction).Others,
        0,
        "the number of packets of the other callback after the removal"
    )
end

function PacketChecks.CheckAddAgain(Test: Test, Direction: Direction): ()
    local Facts = ReadRemoval(Test, Direction)

    if Facts.Problem then
        Test:Fail("a second add of the same callback", "no error", `the error "{Facts.Problem}"`)
    end

    Test:Differs(Facts.Again, 0, "the number of packets of the callback after it was added again")
end

function PacketChecks.CheckBadCallbacks(Test: Test, Direction: Direction): ()
    RakNet.Require(Test)

    if not Env.IsCallable(Test.Target) then
        Test:Fail(Test.TargetName, "a function", `a value of type {typeof(Test.Target)}`)
    end

    for What: string, v: unknown in
        { ["a table"] = {}, ["a string"] = "text", ["a number"] = 5 } :: { [string]: unknown }
    do
        Test:Rejects(`{What} as the callback`, function(): ()
            RakNet.AddWrongCallback(Test, Direction, v)
        end)
    end

    Test:Rejects("nil as the callback", Test.Target, nil)
end

function PacketChecks.CheckConnected(Test: Test, Direction: Direction): ()
    RakNet.Require(Test)

    local Recorder = RakNet.Listen(Test, Direction)
    local Connection: RBXScriptConnection? = Recorder.Connection

    Test:True(Env.Read(Connection, "Connected"), "Connected after Connect")
    PacketChecks.Remove(Test, Recorder)
    Test:False(Env.Read(Connection, "Connected"), "Connected after Disconnect")
end

function PacketChecks.CheckRights(Test: Test, Direction: Direction): ()
    Test:Need("checkcaller")

    local Recorder = RakNet.Traffic(Test, Direction)
    local Rights = Recorder.Rights or Test:Skip("no packet was seen, so no callback ran")

    Test:True(Rights.IsCaller, "the result of checkcaller in the callback")

    if Reflection.CanRead(Recorder.Protected, "ColorMap") then
        Test:True(Rights.CanRead, "the callback can read a protected property, as your script can")
    end
end

function PacketChecks.Payload(Test: Test, Sample: Sample): string
    if Sample.Errors.AsString then
        Test:Fail("the data of the packet", "a string or a buffer", `the error "{Sample.Errors.AsString}"`)
    end

    return Test:Type(Sample.Bytes, "string", "the data of the packet")
end

function PacketChecks.CheckPayload(Test: Test, Direction: Direction): ()
    for _, v: Sample in RakNet.Traffic(Test, Direction).Samples do
        Test:Differs(#PacketChecks.Payload(Test, v), 0, "the number of bytes in the packet")
    end
end

function PacketChecks.CheckBuffer(Test: Test, Direction: Direction): ()
    for _, v: Sample in RakNet.Traffic(Test, Direction).Samples do
        local Text: string = PacketChecks.Payload(Test, v)

        if v.Errors.AsBuffer then
            Test:Fail("Packet.AsBuffer", "a buffer", `the error "{v.Errors.AsBuffer}"`)
        end

        Test:Type(v.Fields.AsBuffer, "buffer", "Packet.AsBuffer")
        Test:Equal(#(v.Packed or ""), #Text, "the number of bytes in Packet.AsBuffer")
        Test:True(v.Packed == Text, "Packet.AsBuffer has the same bytes as Packet.AsString")
    end
end

function PacketChecks.CheckSize(Test: Test, Direction: Direction): ()
    for _, v: Sample in RakNet.Traffic(Test, Direction).Samples do
        local Length: number = #PacketChecks.Payload(Test, v)
        local Size: number = Test:Type(v.Fields.Size, "number", "Packet.Size")

        if v.Fields.Truncated ~= true or Size < Length then
            Test:Equal(Size, Length, "Packet.Size, compared with the length of Packet.AsString")
        end
    end
end

function PacketChecks.CheckPacketId(Test: Test, Direction: Direction): ()
    local IsMissing: boolean = false

    for _, v: Sample in RakNet.Traffic(Test, Direction).Samples do
        local First: number?, PacketId: unknown = string.byte(PacketChecks.Payload(Test, v), 1), v.Fields.PacketId

        if First and PacketId ~= nil then
            Test:Equal(PacketId, First, "Packet.PacketId, compared with the first byte")
        end

        IsMissing = IsMissing or PacketId == nil
    end

    if IsMissing then
        Test:Note("This executor has no Packet.PacketId field. Its docs may leave it out, so this is not a failure")
    end
end

function PacketChecks.CheckArray(Test: Test, Direction: Direction): ()
    for _, v: Sample in RakNet.Traffic(Test, Direction).Samples do
        local Text: string = PacketChecks.Payload(Test, v)

        if not v.IsSmall then
            continue
        end

        local Array: { number } = Test:Type(v.AsArray, "table", "Packet.AsArray")

        Test:Equal(#Array, #Text, "the number of entries in Packet.AsArray")

        for Position = 1, #Text do
            if Array[Position] ~= string.byte(Text, Position) then
                Test:Fail(`entry {Position} of Packet.AsArray`, "the same byte as in Packet.AsString", "another value")
            end
        end
    end
end

function PacketChecks.NetTraffic(Test: Test, Direction: Direction): Recorder
    local Recorder = RakNet.Traffic(Test, Direction)

    if string.sub(Test.TargetName, 1, 4) ~= "net." then
        Test:Skip("only the net library of Volt has this member. A RakNetPacket has other fields")
    end

    return Recorder
end

function PacketChecks.Channels(Test: Test): { any }
    local Channels = Test:Has("ChannelId")
        or Test:Fail("the global ChannelId", "the list of channels that net.send and GetChannel use", "nil")

    return Test:Type(Channels:GetEnumItems(), "table", "the result of ChannelId:GetEnumItems")
end

function PacketChecks.CheckChannel(Test: Test, Direction: Direction): ()
    local Samples: { Sample } = PacketChecks.NetTraffic(Test, Direction).Samples
    local Channels: { any } = PacketChecks.Channels(Test)

    for _, v: Sample in Samples do
        Test:Contains(Channels, v.Channel, "the values of ChannelId, compared with the result of Packet:GetChannel")
    end
end

return PacketChecks
