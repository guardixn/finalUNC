local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")

export type Direction = "Send" | "Receive"
export type Source = "Hook" | "Signal"
export type Names = {
    Add: string,
    Remove: string,
    Signals: { string },
}
export type Sample = {
    Errors: { [string]: string },
    Fields: { [string]: any },
    Bytes: any,
    Again: any,
    Packed: string?,
    AsArray: { number }?,
    IsSmall: boolean?,
    IsNewBuffer: boolean?,
    Channel: any,
}
export type Recorder = {
    Count: number,
    Samples: { Sample },
    Sizes: { { Time: number, Size: number } },
    Protected: SurfaceAppearance,
    Callback: (Packet: any) -> (),
    Do: () -> (),
    Undo: () -> (),
    IsActive: boolean,
    IsClosed: boolean,
    IsReal: boolean,
    KeepsLast: boolean,
    Last: any,
    Mark: string?,
    HasMark: boolean?,
    Rights: { IsCaller: unknown, CanRead: boolean }?,
    Connection: RBXScriptConnection?,
    Missing: string?,
    Problem: string?,
}

local PacketRecorder = {}

local Directions: { [Direction]: Names } = {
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

PacketRecorder.Directions = Directions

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

local function FindSignal(Direction: Direction): (any, string?)
    return Env.FindFirst(Directions[Direction].Signals)
end

function PacketRecorder.FindSender(): any
    return PacketRecorder.FindHook(Directions.Send.Add) or (FindSignal("Send"))
end

local function ReadChannel(Packet: any): any
    return Packet:GetChannel()
end

local function ToText(Data: any): any
    return typeof(Data) == "buffer" and buffer.tostring(Data) or Data
end

local function SampleNetPacket(Packet: any): Sample
    local First, Second = Packet:GetData(), Packet:GetData()
    local HasChannel: boolean, Channel: any = pcall(ReadChannel, Packet)

    return {
        Errors = {},
        Fields = {},
        Bytes = ToText(First),
        Again = ToText(Second),
        IsNewBuffer = not rawequal(First, Second),
        Channel = HasChannel and Channel or nil,
    }
end

local function SampleRakNetPacket(Packet: any): Sample
    local Fields: { [string]: any }, Errors: { [string]: string } = {}, {}

    for _, Key: string in PacketFields do
        local Success: boolean, Value: any = pcall(Env.Index, Packet, Key)

        if Success then
            Fields[Key] = Value
        else
            Errors[Key] = tostring(Value)
        end
    end

    local Bytes: any, IsPacked: boolean = Fields.AsString, typeof(Fields.AsBuffer) == "buffer"
    local IsSmall: boolean = type(Bytes) == "string" and #Bytes <= LargestArray
    local Array: any = IsSmall and Env.Read(Packet, "AsArray") or nil

    Fields.SetData, Fields.Block = type(Env.Read(Packet, "SetData")), type(Env.Read(Packet, "Block"))

    return {
        Errors = Errors,
        Fields = Fields,
        Bytes = Bytes,
        Again = Env.Read(Packet, "AsString"),
        Packed = IsPacked and buffer.tostring(Fields.AsBuffer) or nil,
        AsArray = type(Array) == "table" and table.clone(Array) or nil,
        IsSmall = IsSmall,
    }
end

local function ReadPayload(Packet: any, IsNet: boolean): (string, number)
    local Data: string = IsNet and buffer.tostring(Packet:GetData()) or Packet.AsString

    return Data, IsNet and #Data or math.max(#Data, tonumber(Packet.Size) or 0)
end

local function HasMark(Data: string, Mark: string): boolean
    for _, v: number in MarkParts do
        if string.find(Data, string.sub(Mark, v, v + 15), 1, true) then
            return true
        end
    end

    return false
end

local function TakeSample(Packet: any, IsNet: boolean): Sample
    local Success: boolean, Sample: any = pcall(IsNet and SampleNetPacket or SampleRakNetPacket, Packet)

    if Success then
        return Sample
    end

    return {
        Errors = {
            AsString = tostring(Sample),
        },
        Fields = {},
    }
end

local function LookForMark(Recorder: Recorder, Mark: string, Packet: any, IsNet: boolean): ()
    local Success: boolean, Data: string, Size: number = pcall(ReadPayload, Packet, IsNet)

    if Success then
        Recorder.HasMark = HasMark(Data, Mark)
        table.insert(Recorder.Sizes, {
            Time = os.clock(),
            Size = Size,
        })
    end
end

local function ReadRights(Protected: SurfaceAppearance): { IsCaller: unknown, CanRead: boolean }
    local Success: boolean, IsCaller: unknown = pcall((Env.Find("checkcaller")))

    return {
        IsCaller = Success and IsCaller,
        CanRead = Reflection.CanRead(Protected, "ColorMap"),
    }
end

local function DoNothing(...: any): () end

local function NewRecorder(IsNet: boolean): Recorder
    local Recorder: Recorder = {
        Count = 0,
        Samples = {},
        Sizes = {},
        Protected = Instance.new("SurfaceAppearance"),
        Callback = DoNothing,
        Do = DoNothing,
        Undo = DoNothing,
        IsActive = false,
        IsClosed = false,
        IsReal = false,
        KeepsLast = false,
    }

    Recorder.Callback = function(Packet: any): ()
        if Recorder.IsClosed then
            return
        end

        local Mark: string? = Recorder.Mark

        Recorder.Count += 1
        Recorder.Rights = Recorder.Rights or ReadRights(Recorder.Protected)
        Recorder.Last = Recorder.KeepsLast and Packet or nil

        if Mark and not Recorder.HasMark then
            LookForMark(Recorder, Mark, Packet, IsNet)
        end

        if #Recorder.Samples < MostSamples then
            table.insert(Recorder.Samples, TakeSample(Packet, IsNet))
        end
    end

    return Recorder
end

function PacketRecorder.Close(Recorder: Recorder): ()
    Recorder.IsClosed = true

    if Recorder.IsActive then
        Recorder.IsActive = false
        pcall(Recorder.Undo)
    end
end

local function UseSignal(Recorder: Recorder, Signal: any): ()
    Recorder.Do = function(): ()
        Recorder.Connection = Signal:Connect(Recorder.Callback) or error("Connect returned nil", 0)
    end
    Recorder.Undo = function(): ()
        if Recorder.Connection then
            Recorder.Connection:Disconnect()
        end
    end
end

local function UseHooks(Recorder: Recorder, Names: Names): ()
    local Add: ExecutorTypes.Function? = PacketRecorder.FindHook(Names.Add)
    local Remove: ExecutorTypes.Function? = PacketRecorder.FindHook(Names.Remove)

    if Add == nil or Remove == nil then
        Recorder.Missing = Add == nil and Names.Add or Names.Remove
        return
    end

    Recorder.Do = function(): ()
        Add(Recorder.Callback)
    end
    Recorder.Undo = function(): ()
        Remove(Recorder.Callback)
    end
end

function PacketRecorder.Open(Test: Types.Test, Direction: Direction, Source: Source): Recorder
    local Signal: any, SignalName: string? = nil, nil

    if Source == "Signal" then
        Signal, SignalName = FindSignal(Direction)
    end

    local Recorder = NewRecorder(SignalName ~= nil and string.sub(SignalName, 1, 4) == "net.")

    if Signal ~= nil then
        UseSignal(Recorder, Signal)
    elseif Source == "Signal" then
        Recorder.Missing = Directions[Direction].Signals[1]
    else
        UseHooks(Recorder, Directions[Direction])
    end

    if Recorder.Missing then
        return Recorder
    end

    Recorder.IsActive = true
    Test:Defer(function(): ()
        PacketRecorder.Close(Recorder)
    end)

    local Success: boolean, Problem: unknown = pcall(Recorder.Do)

    Recorder.Problem = not Success and `the error "{tostring(Problem)}"` or nil

    return Recorder
end

return PacketRecorder
