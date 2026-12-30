local Env = require("@finalUNC/Shared/Env")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"hooksignal">

type HookInfo = {
    Function: unknown?,
    Connection: unknown?,
    Index: unknown?,
    IsNative: boolean?,
    Connected: unknown?,
}
type Hooked = {
    Object: NumberValue,
    First: Signals.Recorder,
    Hook: Signals.Recorder,
    Info: HookInfo,
}

local function Hooked(Test: Test, Decide: () -> ...any): Hooked
    local Object = Test:Make("NumberValue")
    local First, Hook = Signals.Recorder(), Signals.Recorder()
    local Native: RBXScriptConnection = Object.Changed:Connect(First.Action)
    local Info: HookInfo = {}

    Signals.Hook(Test, Test.Target, Test:Find("restoresignal"), Object.Changed, function(...: any): ...any
        Hook.Action(...)
        Info.Function = Env.Read((...), "Function")
        Info.Connection = Env.Read((...), "Connection")
        Info.Index = Env.Read((...), "Index")
        Info.IsNative = Info.Connection == Native
        Info.Connected = Env.Read(Info.Connection, "Function")

        return Decide()
    end)

    return {
        Object = Object,
        First = First,
        Hook = Hook,
        Info = Info,
    }
end

local function Allow(): boolean
    return true
end

local function Block(): boolean
    return false
end

local Definition: Types.Definition = {
    Name = "hooksignal",
    Category = "Signals",
    Tier = "Optional",
    Aliases = { "hook_signal" },
    Lane = "Hooks",
    Purpose = "Calls your function before each Luau connection of a signal, and lets it decide if that connection runs",
    Signature = "hooksignal(Signal: RBXScriptSignal, Hook: (Info: {Connection: Connection, Function: any, Index: number?}, ...any) -> boolean): ()",
    Cases = {
        {
            Name = "calls the hook with the info and the event values",
            Level = "Core",
            Expect = "for NumberValue.Value = 5, the hook gets an info value first and then 5",
            Fix = "Replace the call of each Luau slot of this signal. Push the info table first, then the values of the event",
            Run = function(Test: Test)
                local Link = Hooked(Test, Block)

                Link.Object.Value = 5
                Signals.Settle(Test)

                Test:Equal(Link.Hook.Count, 1, "the number of hook calls for one event and one connection")
                Test:Equal(Link.Hook.Values.n, 2, "the number of values that the hook got")
                Test:Differs(Link.Hook.Values[1], nil, "the first value of the hook, which is the info")
                Test:Equal(Link.Hook.Values[2], 5, "the second value of the hook, which is the event value")
            end,
        },
        {
            Name = "false blocks the connection",
            Level = "Core",
            Expect = "the hook runs and returns false, so the connected function does not run",
            Fix = "Call the original function only after the hook returned true. If you add your own connection and leave the original active, the original still runs",
            Run = function(Test: Test)
                local Link = Hooked(Test, Block)

                Link.Object.Value = 5
                Signals.Settle(Test)

                Test:Equal(Link.Hook.Count, 1, "the number of hook calls")
                Test:Equal(Link.First.Count, 0, "the number of calls of the connected function")
            end,
        },
        {
            Name = "true runs the connection with the event values",
            Level = "Core",
            Expect = "the hook returns true, so the connected function runs one time with 5",
            Fix = "After the hook returns true, run the original function one time with the values of the event. Do not pass the info table to it",
            Run = function(Test: Test)
                local Link = Hooked(Test, Allow)

                Link.Object.Value = 5
                Signals.Settle(Test)

                Test:Equal(Link.Hook.Count, 1, "the number of hook calls")
                Test:Equal(Link.First.Count, 1, "the number of calls of the connected function")
                Test:Same(Link.First.Values, table.pack(5), "the values that the connected function got")
            end,
        },
        {
            Name = "stays active after the first event",
            Level = "Core",
            Expect = "two events call the hook two times and the connected function two times",
            Fix = "Keep the slot replaced and keep the reference to the hook until restoresignal. Do not free the reference after the first call",
            Run = function(Test: Test)
                local Link = Hooked(Test, Allow)

                Link.Object.Value = 5
                Signals.Settle(Test)
                Link.Object.Value = 6
                Signals.Settle(Test)

                Test:Equal(Link.Hook.Count, 2, "the number of hook calls for two events")
                Test:Equal(Link.First.Count, 2, "the number of calls of the connected function for two events")
                Test:Equal(Link.First.Values[1], 6, "the value of the second event")
            end,
        },
        {
            Name = "decides for each connection",
            Level = "Strict",
            Expect = "with two connections, the hook runs two times and lets only the first function run",
            Fix = "Call the hook one time for each Luau slot and use its answer only for that slot. Do not make one decision for the whole signal",
            Run = function(Test: Test)
                local Object = Test:Make("NumberValue")
                local First, Second, Count: number = Signals.Recorder(), Signals.Recorder(), 0

                Object.Changed:Connect(First.Action)
                Object.Changed:Connect(Second.Action)
                Signals.Hook(Test, Test.Target, Test:Find("restoresignal"), Object.Changed, function(Info: any): boolean
                    Count += 1

                    return Info.Function == First.Action
                end)

                Object.Value = 5
                Signals.Settle(Test)

                Test:Equal(Count, 2, "the number of hook calls for one event and two connections")
                Test:Equal(First.Count, 1, "the number of calls of the function that the hook allows")
                Test:Equal(Second.Count, 0, "the number of calls of the function that the hook blocks")
            end,
        },
        {
            Name = "Info.Function is the connected function",
            Level = "Strict",
            Expect = "Info.Function is the same function object that the script gave to Connect",
            Fix = "Save the closure reference of the slot before you replace its call, and push that reference. Do not push your own replacement",
            Run = function(Test: Test)
                local Link = Hooked(Test, Block)

                Link.Object.Value = 5
                Signals.Settle(Test)

                Test:Equal(Link.Hook.Count, 1, "the number of hook calls")
                Test:Equal(Link.Info.Function, Link.First.Action, "Info.Function")
            end,
        },
        {
            Name = "Info.Connection is the connection",
            Level = "Strict",
            Expect = "Info.Connection is an object of getconnections with the connected Function, or the RBXScriptConnection from Connect",
            Fix = "Make the same Connection object for the slot that getconnections makes, and put it in the info table",
            Run = function(Test: Test)
                local Link = Hooked(Test, Block)

                Link.Object.Value = 5
                Signals.Settle(Test)

                Test:Equal(Link.Hook.Count, 1, "the number of hook calls")
                Test:Differs(Link.Info.Connection, nil, "Info.Connection")

                if not Link.Info.IsNative then
                    Test:Equal(Link.Info.Connected, Link.First.Action, "Info.Connection.Function")
                end
            end,
        },
        {
            Name = "Info.Index is the position of the connection",
            Level = "Strict",
            Expect = "if the info has Index, it is 0 or 1 for the only connection of a signal",
            Fix = "Count the slots during the dispatch and put the number in the info table. You can also leave the field out, as Athena does",
            Run = function(Test: Test)
                local Link = Hooked(Test, Block)

                Link.Object.Value = 5
                Signals.Settle(Test)

                Test:Equal(Link.Hook.Count, 1, "the number of hook calls")
                Test:OneOf(Link.Info.Index or 0, { 0, 1 }, "Info.Index")
            end,
        },
        {
            Name = "leaves other instances alone",
            Level = "Strict",
            Expect = "the same event of a second instance runs its function and does not call the hook",
            Fix = "Store the hook for the instance pointer together with the event descriptor. All instances of a class share the descriptor",
            Run = function(Test: Test)
                local Link = Hooked(Test, Block)
                local Other, Record = Test:Make("NumberValue"), Signals.Recorder()

                Other.Changed:Connect(Record.Action)
                Other.Value = 6
                Link.Object.Value = 5
                Signals.Settle(Test)

                Test:Equal(Record.Count, 1, "the number of calls on the instance without a hook")
                Test:Equal(Link.Hook.Count, 1, "the number of hook calls")
            end,
        },
        {
            Name = "uses the first return value of the hook",
            Level = "Strict",
            Expect = "false, true blocks the connection, and true, false runs it",
            Fix = "Read the first result of the hook, not the value on the top of the stack. Set a fixed result count in lua_pcall, or use the index of the first result",
            Run = function(Test: Test)
                local Decision: boolean = false
                local Link = Hooked(Test, function(): (boolean, boolean)
                    return Decision, not Decision
                end)

                Link.Object.Value = 5
                Signals.Settle(Test)
                Test:Equal(Link.First.Count, 0, "the number of calls after the hook returned false, true")

                Decision = true
                Link.Object.Value = 6
                Signals.Settle(Test)
                Test:Equal(Link.First.Count, 1, "the number of calls after the hook returned true, false")
            end,
        },
        {
            Name = "hook keeps the rights of its script",
            Level = "Strict",
            Expect = "the hook can call Instance:GetDebugId(), as it can in a normal thread",
            Fix = "Run the hook in a thread that has the identity and the capabilities of the thread that called hooksignal, not those of the event",
            Run = function(Test: Test)
                local HasRight: boolean? = nil
                local Link = Hooked(Test, function(): boolean
                    HasRight = Identity.CanReadId(Test:Make("Folder"))

                    return true
                end)

                Link.Object.Value = 5
                Signals.Settle(Test)
                Test:Equal(Link.Hook.Count, 1, "the number of hook calls")
                Identity.CheckRights(Test, HasRight, "the hook")
            end,
        },
        {
            Name = "keeps the number of event values",
            Level = "Strict",
            Expect = 'for Fire(1, nil, "z"), the hook gets the info and 3 values, and the connected function gets 3 values',
            Fix = "Use the real stack count for the event values, also when one of them is nil",
            Run = function(Test: Test)
                local Object = Test:Make("BindableEvent")
                local Record, Hook = Signals.Recorder(), Signals.Recorder()

                Object.Event:Connect(Record.Action)
                Signals.Hook(Test, Test.Target, Test:Find("restoresignal"), Object.Event, function(...: any): boolean
                    Hook.Action(select(2, ...))

                    return true
                end)

                Object:Fire(1, nil, "z")
                Signals.Settle(Test)

                Test:Same(Hook.Values, table.pack(1, nil, "z"), "the event values that the hook got")
                Test:Same(Record.Values, table.pack(1, nil, "z"), "the values that the connected function got")
            end,
        },
    },
}

return Definition
