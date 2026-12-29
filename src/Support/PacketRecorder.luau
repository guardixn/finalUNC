local Env = require("@finalUNC/Core/Env")
local Reflection = require("@finalUNC/Support/Reflection")
local Types = require("@finalUNC/Types")

local PacketRecorder = {}

PacketRecorder.Directions = {
    Send = {
        Add = "raknet.addsendhook",
        Remove = "raknet.removesendhook",
        Signals = { "RakNet.OnPacketSend", "raknet.OnPacketSend", "net.on_send" },
    },
    Receive = {
        Add = "raknet.addreceivehook",
        Remove = "raknet.removereceivehook",
        Signals = { "RakNet.OnPacketReceive", "raknet.OnPacketReceive", "net.on_receive" },
    },
}

local PacketFields: { string } = {
    "AsString",
    "AsBuffer",
    "Size",
    "PacketId",
    "Priority",
    "Reliability",
    "OrderingChannel",
    "Transport",
    "Truncated",
    "SetData",
    "Block",
}

local MostSamples: number = 32
local LargestArray: number = 2048
local MarkParts: { number } = { 1, 233, 465 }

function PacketRecorder.FindHook(Name: string): any
    for _, v: string in Env.NamesOf(Name) do
        local Found = string.sub(v, 1, 4) ~= "net." and Env.Resolve(v) or nil

        if Found then
            return Found
        end
    end

    return nil
end

local function FindSignal(Direction: string): (any, string?)
    return Env.FindFirst(PacketRecorder.Directions[Direction].Signals)
end

function PacketRecorder.FindSender(): any
    return PacketRecorder.FindHook(PacketRecorder.Directions.Send.Add) or (FindSignal("Send"))
end

local function ReadChannel(Packet: any): any
    return Packet:GetChannel()
end

local function SampleNetPacket(Packet: any): any
    local First, Second = Packet:GetData(), Packet:GetData()
    local HasChannel: boolean, Channel: any = pcall(ReadChannel, Packet)

    return {
        Bytes = typeof(First) == "buffer" and buffer.tostring(First) or First,
        IsNewBuffer = not rawequal(First, Second),
        Channel = HasChannel and Channel or nil,
        Errors = {},
    }
end

local function SampleRakNetPacket(Packet: any): any
    local Sample: { [string]: any } = {
        Errors = {},
    }

    for _, Key: string in PacketFields do
        local Success: boolean, Value: any = pcall(Env.Index, Packet, Key)

        if Success then
            Sample[Key] = Value
        else
            Sample.Errors[Key] = tostring(Value)
        end
    end

    local HasAgain: boolean, Again: any = pcall(Env.Index, Packet, "AsString")

    Sample.Bytes = Sample.AsString
    Sample.Again = HasAgain and Again or nil
    Sample.Packed = typeof(Sample.AsBuffer) == "buffer" and buffer.tostring(Sample.AsBuffer) or nil
    Sample.SetData, Sample.Block = type(Sample.SetData), type(Sample.Block)

    if type(Sample.Bytes) == "string" and #Sample.Bytes <= LargestArray then
        local HasArray: boolean, Array: any = pcall(Env.Index, Packet, "AsArray")

        Sample.IsSmall = true
        Sample.AsArray = HasArray and type(Array) == "table" and table.clone(Array) or nil
    end

    return Sample
end

local function ReadPayload(Packet: any, IsNet: boolean): (string, number)
    if IsNet then
        local Data: string = buffer.tostring(Packet:GetData())

        return Data, #Data
    end

    return Packet.AsString, math.max(#Packet.AsString, tonumber(Packet.Size) or 0)
end

local function HasMark(Data: string, Mark: string): boolean
    for _, v: number in MarkParts do
        if string.find(Data, string.sub(Mark, v, v + 15), 1, true) then
            return true
        end
    end

    return false
end

local function NewRecorder(IsNet: boolean): any
    local TakeSample: (any) -> any = IsNet and SampleNetPacket or SampleRakNetPacket
    local CheckCaller: any = Env.Find("checkcaller")
    local Protected = Instance.new("SurfaceAppearance")
    local Recorder: { [string]: any } = {
        Count = 0,
        Samples = {},
        Sizes = {},
    }

    local function LookForMark(Packet: any): ()
        local Success: boolean, Data: any, Size: any = pcall(ReadPayload, Packet, IsNet)

        if Success then
            Recorder.HasMark = HasMark(Data, Recorder.Mark)
            table.insert(Recorder.Sizes, {
                Time = os.clock(),
                Size = Size,
            })
        end
    end

    local function ReadRights(): any
        local Success: boolean, IsCaller: any = pcall(CheckCaller)

        return {
            IsCaller = Success and IsCaller,
            CanRead = Reflection.CanRead(Protected, "ColorMap"),
        }
    end

    Recorder.Protected = Protected
    Recorder.Callback = function(Packet: any)
        if Recorder.Closed then
            return
        end

        Recorder.Count += 1
        Recorder.Rights = Recorder.Rights or ReadRights()
        Recorder.Last = Recorder.KeepsLast and Packet or nil

        if Recorder.Mark and not Recorder.HasMark then
            LookForMark(Packet)
        end

        if #Recorder.Samples >= MostSamples then
            return
        end

        local Success: boolean, Sample: any = pcall(TakeSample, Packet)

        if not Success then
            Sample = {
                Errors = {
                    AsString = tostring(Sample),
                },
            }
        end

        table.insert(Recorder.Samples, Sample)
    end

    return Recorder
end

function PacketRecorder.Close(Recorder: any): ()
    Recorder.Closed = true

    if Recorder.IsActive then
        Recorder.IsActive = false
        pcall(Recorder.Undo)
    end
end

local function UseSignal(Recorder: any, Signal: any): ()
    Recorder.Do = function()
        Recorder.Connection = Signal:Connect(Recorder.Callback)

        if Recorder.Connection == nil then
            error("Connect returned nil", 0)
        end
    end
    Recorder.Undo = function()
        Recorder.Connection:Disconnect()
    end
end

local function UseHooks(Recorder: any, Names: any): ()
    local Add, Remove = PacketRecorder.FindHook(Names.Add), PacketRecorder.FindHook(Names.Remove)

    if Add == nil or Remove == nil then
        Recorder.Missing = Add == nil and Names.Add or Names.Remove
        return
    end

    Recorder.Do = function()
        Add(Recorder.Callback)
    end
    Recorder.Undo = function()
        Remove(Recorder.Callback)
    end
end

function PacketRecorder.Open(Test: Types.Test, Direction: string, Source: string): any
    local Signal: any, SignalName: string? = nil, nil

    if Source == "Signal" then
        Signal, SignalName = FindSignal(Direction)
    end

    local Recorder = NewRecorder(SignalName ~= nil and string.sub(SignalName, 1, 4) == "net.")

    if Signal ~= nil then
        UseSignal(Recorder, Signal)
    elseif Source == "Signal" then
        Recorder.Missing = PacketRecorder.Directions[Direction].Signals[1]
    else
        UseHooks(Recorder, PacketRecorder.Directions[Direction])
    end

    if Recorder.Missing then
        return Recorder
    end

    Recorder.IsActive = true
    Test:Defer(function()
        PacketRecorder.Close(Recorder)
    end)

    local Success: boolean, Problem: any = pcall(Recorder.Do)

    Recorder.Problem = not Success and `the error "{tostring(Problem)}"` or nil

    return Recorder
end

return PacketRecorder
