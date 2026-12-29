local Env = require("@finalUNC/Core/Env")
local Instances = require("@finalUNC/Support/Instances")
local Judge = require("@finalUNC/Support/Judge")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Signals = {
    Types = {
        Boolean = { "boolean", "bool" },
        Number = { "number", "int", "int64", "float", "double" },
    },
}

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
local Proven: { [any]: boolean } = {}

function Signals.Recorder(): any
    local Record: { [string]: any } = {
        Count = 0,
        Values = table.pack(),
    }

    Record.Action = function(...: any)
        Record.Count += 1
        Record.Values = table.pack(...)
    end

    return Record
end

function Signals.Settle(Test: Types.Test): ()
    local Fence, Arrived: boolean = Test:Make("BindableEvent"), false

    Fence.Event:Connect(function()
        Arrived = true
    end)
    Fence:Fire()

    local Success: boolean = Test:Until(function(): boolean
        return Arrived
    end, 5)

    if not Success then
        Test:Fail("an event of a different instance", "a normal call of its handler", "no call in 5 seconds")
    end

    task.wait()
end

local function Prove(Test: Types.Test, Action: any, Proof: (any, any) -> boolean): boolean
    if Action ~= nil and Proven[Action] == nil then
        Proven[Action] = Proof(Test, Action)
    end

    return Proven[Action or false] == true
end

local function ShowsConnection(Test: Types.Test, GetConnections: any): boolean
    local Object, Record, Text: string = Test:Make("BindableEvent"), Signals.Recorder(), Test:Random()

    Object.Event:Connect(Record.Action)

    local Success: boolean, List: any = pcall(GetConnections, Object.Event)
    local Entry: any = Success and type(List) == "table" and List[1] or nil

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

local function FindConnections(Test: Types.Test): any
    local GetConnections: any = Env.Find("getconnections")

    return Prove(Test, GetConnections, ShowsConnection) and GetConnections or nil
end

function Signals.NeedConnections(Test: Types.Test): (any) -> { any }
    local GetConnections = Test:Need("getconnections")

    if not FindConnections(Test) then
        Test:Skip(
            "getconnections does not show a real connection in this executor, so this check proves nothing. See its own result"
        )
    end

    return GetConnections
end

function Signals.List(
    Test: Types.Test,
    GetConnections: (any) -> { any },
    Signal: any,
    Want: number,
    What: string
): { any }
    local List = Test:Type(GetConnections(Signal), "table", "the return value of getconnections")

    Test:Equal(#List, Want, What)

    return List
end

function Signals.Only(Test: Types.Test, GetConnections: (any) -> { any }, Signal: any): any
    return Signals.List(Test, GetConnections, Signal, 1, "the number of entries for a signal with one connection")[1]
end

function Signals.Pair(Test: Types.Test, GetConnections: (any) -> { any }): any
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

function Signals.Link(Test: Types.Test, Action: ((...any) -> ...any)?): any
    local Object, Record = Test:Make("NumberValue"), Signals.Recorder()
    local Native: RBXScriptConnection = Object.Changed:Connect(Action or Record.Action)
    local Success: boolean, List: any = pcall(FindConnections(Test), Object.Changed)

    return {
        Object = Object,
        Record = Record,
        Native = Native,
        Entry = Success and type(List) == "table" and List[1] or nil,
    }
end

function Signals.LinkFromThread(Test: Types.Test): any
    local Link: any = nil

    FindConnections(Test)

    local Thread: thread = task.spawn(function()
        Link = Signals.Link(Test)
        coroutine.yield()
    end)

    Link.Thread = Thread
    Test:Defer(function()
        task.cancel(Thread)
    end)

    return Link
end

function Signals.Call(Test: Types.Test, What: string, Action: (...any) -> ...any, Link: any, ...: any): ...any
    if Link.Entry == nil then
        return Test:Runs(What, Action, Link.Native, ...)
    end

    local Results = table.pack(pcall(Action, Link.Entry, ...))

    if Results[1] then
        return table.unpack(Results, 2, Results.n)
    end

    local Problem: any = Results[2]

    Results = table.pack(pcall(Action, Link.Native, ...))

    if Results[1] then
        return table.unpack(Results, 2, Results.n)
    end

    local First: string, Second: string = Test.Describe(Problem), Test.Describe(Results[2])

    local Got: string = `{First} with the object of getconnections, and {Second} with the RBXScriptConnection`

    return Test:Fail(What, "no error", Got)
end

function Signals.NeedEntry(Test: Types.Test): (any) -> { any }
    local GetConnections, Link = Signals.NeedConnections(Test), Signals.Link(Test)

    Signals.Call(Test, `{Test.TargetName} on a connection of this script`, Test.Target, Link)

    if not pcall(Test.Target, Link.Entry) then
        Test:Skip("this function does not take the object from getconnections, and this check has no other one")
    end

    return GetConnections
end

function Signals.Disable(Test: Types.Test, Link: any): ()
    if Link.Entry then
        pcall(function(): ()
            Link.Entry:Disable()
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

local function StopsConnection(Test: Types.Test, HookSignal: any): boolean
    local Object, Record, Count: number = Test:Make("NumberValue"), Signals.Recorder(), 0

    Object.Changed:Connect(Record.Action)

    local Success: boolean = pcall(HookSignal, Object.Changed, function(): boolean
        Count += 1

        return false
    end)

    Object.Value = 1
    Signals.Settle(Test)
    pcall(Signals.FindRestore(), Object.Changed)

    return Success and Count > 0 and Record.Count == 0
end

function Signals.NeedHook(Test: Types.Test): any
    local HookSignal = Test:Need("hooksignal")

    if not Prove(Test, HookSignal, StopsConnection) then
        Test:Skip(
            "hooksignal does not stop a connection in this executor, so this check proves nothing. See its own result"
        )
    end

    return HookSignal
end

function Signals.Engine(Test: Types.Test, GetConnections: (any) -> { any }): { any }
    local Service, Found: { any } = Instances.Service(Test, "UserInputService"), {}
    local Sources: { any } =
        { Service.InputBegan, Service.WindowFocused, game.DescendantAdded, Instances.LocalPlayer(Test).Idled }

    for _, v: any in Sources do
        for _, Entry: any in GetConnections(v) do
            table.insert(Found, Entry)
        end
    end

    return Found
end

function Signals.Frame(Test: Types.Test): any
    local Container = Instances.LocalPlayer(Test):FindFirstChildOfClass("PlayerGui")

    if not Container then
        Test:Skip("this game has no PlayerGui for the local player")
    end

    local Screen = Test:Make("ScreenGui", {
        Name = Test:Random(),
        Parent = Container,
    })

    return Test:Make("Frame", {
        BackgroundTransparency = 1,
        Parent = Screen,
    })
end

function Signals.Wheel(Test: Types.Test): any
    return (Lobby.Find("Gui", "Wheel") or Signals.Frame(Test)).MouseWheelForward
end

function Signals.SendsWheel(Test: Types.Test, Replicate: any): boolean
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

function Signals.CheckListener(Test: Types.Test, Fire: any): ()
    local What: string = "a private listener of a game script"
    local Silent = Lobby.NeedFixture(Test, "Shared", "Objects.Silent", What)
    local Count: number = tonumber(Judge.Mark(Test, "FireListener")) or 0

    for _ = 1, Count do
        Fire(Silent.ReturnPressedFromOnScreenKeyboard)
    end

    Signals.Settle(Test)
    Test:True(Judge.Seen(Test, "FireListener"), `the server saw that {What} ran {Count} times`)
end

local function ReadEvents(ClassName: string): { any }
    local Success: boolean, List: any = pcall(function(): any
        return game:GetService("ReflectionService"):GetEventsOfClass(ClassName)
    end)

    return Success and type(List) == "table" and List or {}
end

function Signals.RandomEvents(Test: Types.Test, Count: number): { any }
    local Found: { any } = {}

    for _, ClassName: string in Values.Shuffle(EventClasses) do
        local Object = Test:Make(ClassName)

        for _, v: any in Values.Shuffle(ReadEvents(ClassName)) do
            local Signal: any, First: any = Env.Read(Object, v.Name), v.Parameters[1]
            local IsFree: boolean = First ~= nil and First.Type.EngineType == "Tuple"

            if table.find(BaseClasses, v.Owner) or typeof(Signal) ~= "RBXScriptSignal" or IsFree then
                continue
            end

            Found[#Found + 1] = {
                Name = `{ClassName}.{v.Name}`,
                Object = Object,
                Event = v.Name,
                Signal = Signal,
                Parameters = v.Parameters,
            }
            break
        end

        if #Found == Count then
            return Found
        end
    end

    return Test:Skip("ReflectionService of this client does not list the events of a class")
end

function Signals.CountTypes(Types: any): number
    local First: any = Types[1]
    local Name = type(First) == "table" and First.Type or First

    return #Types == 1 and Name == "Variant" and 0 or #Types
end

function Signals.Hook(
    Test: Types.Test,
    HookSignal: any,
    RestoreSignal: any,
    Signal: any,
    Hook: (...any) -> ...any
): () -> ()
    local Active: boolean = true

    local function Restore(): ()
        if not Active then
            return
        end

        Active = false
        RestoreSignal(Signal)
    end

    HookSignal(Signal, Hook)

    if RestoreSignal then
        Test:Defer(Restore)
    end

    return Restore
end

function Signals.FindRestore(): any
    return (Env.Find("restoresignal"))
end

return Signals
