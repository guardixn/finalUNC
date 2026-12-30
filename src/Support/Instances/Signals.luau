local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Instances = require("@finalUNC/Support/Instances/Instances")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type GetConnections = ExecutorTypes.Of<"getconnections">
type HookSignal = ExecutorTypes.Of<"hooksignal">
type RestoreSignal = ExecutorTypes.Of<"restoresignal">
type Signal = RBXScriptSignal<...any>

export type Recorder = {
    Count: number,
    Values: { n: number, [number]: any },
    Action: (...any) -> (),
}
export type Link = {
    Native: RBXScriptConnection,
    Entry: ExecutorTypes.Connection?,
}
export type OwnLink = Link & {
    Object: NumberValue,
    Record: Recorder,
}
export type Pair = {
    Object: NumberValue,
    First: Recorder,
    Second: Recorder,
    Native: RBXScriptConnection,
    Entry: ExecutorTypes.Connection,
}
export type Parameter = {
    Name: string,
    Type: { EngineType: string },
}
export type Event = {
    Name: string,
    Owner: string,
    Parameters: { Parameter },
}
export type RandomEvent = {
    Name: string,
    Object: Instance,
    Event: string,
    Signal: Signal,
    Parameters: { Parameter },
}

local Signals = {}

Signals.BooleanTypes = { "boolean", "bool" } :: { unknown }
Signals.NumberTypes = { "number", "int", "int64", "float", "double" } :: { unknown }

local EventClasses: { string } = {
    "ClickDetector",
    "DragDetector",
    "Frame",
    "Humanoid",
    "Part",
    "ProximityPrompt",
    "ScrollingFrame",
    "Sound",
    "TextBox",
    "TextButton",
    "Tool",
    "UIDragDetector",
    "VideoFrame",
}

local BaseClasses: { string } = { "Object", "Instance" }
local ThreadCount: number = 5
local Proven: { [unknown]: boolean } = {}

function Signals.Recorder(): Recorder
    local Record: Recorder

    Record = {
        Count = 0,
        Values = table.pack(),
        Action = function(...: any): ()
            Record.Count += 1
            Record.Values = table.pack(...)
        end,
    }

    return Record
end

function Signals.Settle(Test: Types.Test): ()
    local Fence, HasArrived: boolean = Test:Make("BindableEvent"), false

    Fence.Event:Connect(function(): ()
        HasArrived = true
    end)
    Fence:Fire()
    Test:Until(function(): boolean
        return HasArrived
    end, 5)

    if not HasArrived then
        Test:Fail("an event of a different instance", "a normal call of its handler", "no call in 5 seconds")
    end

    task.wait()
end

local function Prove(Test: Types.Test, Action: unknown, Try: (Test: Types.Test, Action: any) -> boolean): boolean
    if Proven[Action] == nil then
        Proven[Action] = Try(Test, Action)
    end

    return Proven[Action]
end

local function ShowsConnection(Test: Types.Test, GetConnections: GetConnections): boolean
    local Object, Record, Text: string = Test:Make("BindableEvent"), Signals.Recorder(), Test:Random()

    Object.Event:Connect(Record.Action)

    local Success: boolean, List: any = pcall(GetConnections, Object.Event)
    local Entry: any = Success and Env.Read(List, 1) or nil

    if Env.Read(Entry, "Function") == Record.Action then
        return true
    end

    pcall(function(): ()
        Entry:Fire(Text)
    end)

    return Test:Until(function(): boolean
        return Record.Values[1] == Text
    end, 0.5)
end

local function FindConnections(Test: Types.Test): GetConnections?
    local GetConnections = Test:Find("getconnections")

    return GetConnections and Prove(Test, GetConnections, ShowsConnection) and GetConnections or nil
end

function Signals.NeedConnections(Test: Types.Test): GetConnections
    Test:Need("getconnections")

    return FindConnections(Test)
        or Test:Skip(
            "getconnections does not show a real connection in this executor, so this check proves nothing. See its own result"
        )
end

function Signals.List(
    Test: Types.Test,
    GetConnections: GetConnections,
    Signal: Signal,
    Want: number,
    What: string
): { ExecutorTypes.Connection }
    local List = Test:Type(GetConnections(Signal), "table", "the return value of getconnections")

    Test:Equal(#List, Want, What)

    return List
end

function Signals.Only(Test: Types.Test, GetConnections: GetConnections, Signal: Signal): ExecutorTypes.Connection
    return Signals.List(Test, GetConnections, Signal, 1, "the number of entries for a signal with one connection")[1]
end

function Signals.Pair(Test: Types.Test, GetConnections: GetConnections): Pair
    local Object = Test:Make("NumberValue")
    local First, Second = Signals.Recorder(), Signals.Recorder()
    local Native: RBXScriptConnection = Object.Changed:Connect(First.Action)
    local Entry = Signals.Only(Test, GetConnections, Object.Changed)

    Object.Changed:Connect(Second.Action)

    return {
        Object = Object,
        First = First,
        Second = Second,
        Native = Native,
        Entry = Entry,
    }
end

function Signals.Link(Test: Types.Test, Action: ((...any) -> ())?): OwnLink
    local Object, Record = Test:Make("NumberValue"), Signals.Recorder()
    local Native: RBXScriptConnection = Object.Changed:Connect(Action or Record.Action)
    local GetConnections = FindConnections(Test)

    return {
        Object = Object,
        Record = Record,
        Native = Native,
        Entry = GetConnections and GetConnections(Object.Changed)[1],
    }
end

function Signals.LinksFromThreads(Test: Types.Test): { [thread]: OwnLink }
    local Links: { [thread]: OwnLink } = {}

    FindConnections(Test)

    for _ = 1, ThreadCount do
        local Thread: thread = task.spawn(function(): ()
            Links[coroutine.running()] = Signals.Link(Test)
            coroutine.yield()
        end)

        Test:Defer(function(): ()
            task.cancel(Thread)
        end)
    end

    return Links
end

function Signals.Call(Test: Types.Test, What: string, Action: (...any) -> ...any, Link: Link, ...: any): ...any
    if Link.Entry == nil then
        return Test:Runs(What, Action, Link.Native, ...)
    end

    local Results = table.pack(pcall(Action, Link.Entry, ...))

    if Results[1] then
        return table.unpack(Results, 2, Results.n)
    end

    local Problem: unknown = Results[2]

    Results = table.pack(pcall(Action, Link.Native, ...))

    if Results[1] then
        return table.unpack(Results, 2, Results.n)
    end

    local First: string, Second: string = Test.Describe(Problem), Test.Describe(Results[2])
    local Got: string = `{First} with the object of getconnections, and {Second} with the RBXScriptConnection`

    return Test:Fail(What, "no error", Got)
end

function Signals.NeedEntry(Test: Types.Test): GetConnections
    local GetConnections, Link = Signals.NeedConnections(Test), Signals.Link(Test)

    Signals.Call(Test, `{Test.TargetName} on a connection of this script`, Test.Target, Link)

    if not pcall(Test.Target, Link.Entry) then
        Test:Skip("this function does not take the object from getconnections, and this check has no other one")
    end

    return GetConnections
end

function Signals.Disable(Test: Types.Test, Link: OwnLink): ()
    local Entry = Link.Entry

    if Entry then
        pcall(function(): ()
            Entry:Disable()
        end)
    else
        pcall(Env.Find("setconnectionenabled") or Env.Find("disableconnection"), Link.Native, false)
    end

    Link.Object.Value += 1
    Signals.Settle(Test)

    if Link.Record.Count > 0 or not Link.Native.Connected then
        Test:Skip("this check needs a disabled connection, and no function of this executor can make one")
    end
end

local function StopsConnection(Test: Types.Test, HookSignal: HookSignal): boolean
    local Object, Record, Count: number = Test:Make("NumberValue"), Signals.Recorder(), 0

    Object.Changed:Connect(Record.Action)

    local Success: boolean = pcall(HookSignal, Object.Changed, function(): boolean
        Count += 1

        return false
    end)

    Object.Value = 1
    Signals.Settle(Test)
    pcall((Env.Find("restoresignal")), Object.Changed)

    return Success and Count > 0 and Record.Count == 0
end

function Signals.NeedHook(Test: Types.Test): HookSignal
    local HookSignal = Test:Need("hooksignal")

    if not Prove(Test, HookSignal, StopsConnection) then
        Test:Skip(
            "hooksignal does not stop a connection in this executor, so this check proves nothing. See its own result"
        )
    end

    return HookSignal
end

function Signals.Engine(Test: Types.Test, GetConnections: GetConnections): { ExecutorTypes.Connection }
    local Service = Instances.Real(Test, game:GetService("UserInputService"))
    local Found: { ExecutorTypes.Connection } = {}
    local Sources: { Signal } =
        { Service.InputBegan, Service.WindowFocused, game.DescendantAdded, Instances.LocalPlayer(Test).Idled }

    for _, v: Signal in Sources do
        for _, Entry: ExecutorTypes.Connection in GetConnections(v) do
            table.insert(Found, Entry)
        end
    end

    return Found
end

function Signals.NeedGameSignal(Test: Types.Test, Name: string): Signal
    local Event = Lobby.NeedFixture(Test, "Shared", `Objects.Signals.{Name}`, "known connections of a game script")

    return Test:Type(Env.Read(Event, "Event"), "RBXScriptSignal", `the signal {Name} of the lobby`)
end

function Signals.Frame(Test: Types.Test): Frame
    local Container: PlayerGui = Instances.LocalPlayer(Test):FindFirstChildOfClass("PlayerGui")
        or Test:Skip("this game has no PlayerGui for the local player")

    local Screen = Test:Make("ScreenGui", {
        Name = Test:Random(),
        Parent = Container,
    })

    return Test:Make("Frame", {
        BackgroundTransparency = 1,
        Parent = Screen,
    })
end

function Signals.Wheel(Test: Types.Test): Signal
    return (Lobby.Find("Gui", "Wheel") or Signals.Frame(Test)).MouseWheelForward
end

function Signals.SendsWheel(Test: Types.Test, Replicate: ExecutorTypes.Of<"replicatesignal">): boolean
    local X: string?, Y: string? = string.match(Judge.Mark(Test, "SendWheel"), "^(%d+) (%d+)$")

    pcall(Replicate, Signals.Wheel(Test), tonumber(X), tonumber(Y))

    return Judge.WaitFor(function(): boolean
        return Judge.Seen(Test, "SendWheel")
    end)
end

function Signals.NeedReplication(Test: Types.Test): ()
    local Replicate = Test:Need("replicatesignal")

    Lobby.Need(Test, "a server that can show that replicatesignal reaches it")

    if not Prove(Test, Replicate, Signals.SendsWheel) then
        Test:Skip(
            "replicatesignal does not reach the server in this executor, so this check proves nothing. See its own result"
        )
    end
end

function Signals.CheckFire(Test: Types.Test, Fire: ExecutorTypes.Of<"firesignal">): ()
    local Signal, Text: string, Number: number = Test:Make("Sound").DidLoop, Test:Random(), Values.RandomNumber()
    local Records: { Recorder } = {}

    for Position = 1, 3 do
        Records[Position] = Signals.Recorder()
        Signal:Connect(Records[Position].Action)
    end

    Test:Runs(`{Test.TargetName} with a text and a number`, Fire, Signal, Text, Number)
    Test:Until(function(): boolean
        return Records[1].Count > 0 and Records[2].Count > 0 and Records[3].Count > 0
    end)
    Signals.Settle(Test)

    for Position: number, v: Recorder in Records do
        Test:Equal(v.Count, 1, `the number of calls of function {Position}`)
        Test:Same(v.Values, table.pack(Text, Number), `the values that function {Position} got`)
    end
end

function Signals.CheckListener(Test: Types.Test, Fire: ExecutorTypes.Of<"firesignal">): ()
    local What: string = "a private listener of a game script"
    local Silent = Lobby.NeedFixture(Test, "Shared", "Objects.Silent", What)
    local Count: number = tonumber(Judge.Mark(Test, "FireListener")) or 0

    for _ = 1, Count do
        Fire(Silent.ReturnPressedFromOnScreenKeyboard)
    end

    Signals.Settle(Test)
    Test:True(Judge.Seen(Test, "FireListener"), `the server saw that {What} ran {Count} times`)
end

function Signals.HasNoCaller(Test: Types.Test, What: string, Fire: (Signal) -> ()): ()
    local Object, Seen: string? = Test:Make("NumberValue"), nil

    Object.Changed:Connect(function(): ()
        Seen = debug.info(2, "s") or "nobody"
    end)
    Fire(Object.Changed)
    Test:Until(function(): boolean
        return Seen ~= nil
    end)
    Test:Equal(Seen, "nobody", `the caller that a function sees when {What} runs it`)
end

local function NewCopy(Test: Types.Test, ClassName: string): Instance
    local Object: Instance = Instance.new(ClassName)
    local Copy = Instances.Clone(Test, Object)

    Object:Destroy()
    Test:Type(Copy, "Instance", `a copy of a new {ClassName}`)

    return Copy
end

function Signals.OfCopy(Test: Types.Test, ClassName: string, Event: string): Signal
    return Test:Type(Env.Read(NewCopy(Test, ClassName), Event), "RBXScriptSignal", `the signal {ClassName}.{Event}`)
end

local function ReadEvents(ClassName: string): { Event }
    local Success: boolean, List: any = pcall(function(): any
        return game:GetService("ReflectionService"):GetEventsOfClass(ClassName)
    end)

    return Success and type(List) == "table" and List or {}
end

local function PickEvent(Test: Types.Test, ClassName: string): RandomEvent?
    local Object: Instance = NewCopy(Test, ClassName)

    for _, v: Event in Values.Shuffle(ReadEvents(ClassName)) do
        local Signal: any, First: Parameter? = Env.Read(Object, v.Name), v.Parameters[1]
        local TakesAll: boolean = First ~= nil and First.Type.EngineType == "Tuple"

        if not table.find(BaseClasses, v.Owner) and typeof(Signal) == "RBXScriptSignal" and not TakesAll then
            return {
                Name = `{ClassName}.{v.Name}`,
                Object = Object,
                Event = v.Name,
                Signal = Signal,
                Parameters = v.Parameters,
            }
        end
    end

    return nil
end

function Signals.RandomEvents(Test: Types.Test, Count: number): { RandomEvent }
    local Found: { RandomEvent } = {}

    for _, ClassName: string in Values.Shuffle(EventClasses) do
        local Event: RandomEvent? = PickEvent(Test, ClassName)

        if Event then
            table.insert(Found, Event)
        end

        if #Found == Count then
            return Found
        end
    end

    return Test:Skip("ReflectionService of this client does not list the events of a class")
end

function Signals.CountTypes(List: { any }): number
    local First: any = List[1]
    local Name: unknown = type(First) == "table" and First.Type or First

    return #List == 1 and Name == "Variant" and 0 or #List
end

function Signals.Hook(
    Test: Types.Test,
    HookSignal: HookSignal,
    RestoreSignal: RestoreSignal?,
    Signal: Signal,
    Hook: (Info: any, ...any) -> ...any
): () -> ()
    local IsActive: boolean = true

    local function Restore(): ()
        if IsActive and RestoreSignal then
            IsActive = false
            RestoreSignal(Signal)
        end
    end

    HookSignal(Signal, Hook)
    Test:Defer(Restore)

    return Restore
end

return Signals
