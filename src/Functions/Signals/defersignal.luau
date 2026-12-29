local Signals = require("@finalUNC/Support/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"defersignal">

local Definition: Types.Definition = {
    Name = "defersignal",
    Category = "Signals",
    Tier = "Extended",
    Aliases = { "defer_signal" },
    Purpose = "Runs all Luau functions that are connected to a signal, but after the current thread yields or ends",
    Signature = "defersignal(Signal: RBXScriptSignal, ...: any): ()",
    Cases = {
        {
            Name = "runs each connected function once",
            Level = "Core",
            Expect = "two connections of one BindableEvent each run one time",
            Fix = "Walk the whole slot list of the signal and give each function to task.defer, with its own thread",
            Run = function(Test: Test)
                local Object = Test:Make("BindableEvent")
                local First, Second = Signals.Recorder(), Signals.Recorder()

                Object.Event:Connect(First.Action)
                Object.Event:Connect(Second.Action)
                Test:Runs("defersignal", Test.Target, Object.Event)
                Test:Until(function(): boolean
                    return First.Count > 0 and Second.Count > 0
                end)
                Signals.Settle(Test)

                Test:Equal(First.Count, 1, "the number of calls of the first function")
                Test:Equal(Second.Count, 1, "the number of calls of the second function")
            end,
        },
        {
            Name = "waits for the current thread",
            Level = "Core",
            Expect = "the function did not run on the line after the call, and it runs later",
            Fix = "Put the calls into the queue of task.defer. This function must not be a second name for firesignal",
            Run = function(Test: Test)
                local Object, Record = Test:Make("BindableEvent"), Signals.Recorder()

                Object.Event:Connect(Record.Action)
                Test.Target(Object.Event)
                Test:Equal(Record.Count, 0, "the number of calls on the line after defersignal")
                Test:True(
                    Test:Until(function(): boolean
                        return Record.Count > 0
                    end),
                    "the function ran later"
                )
            end,
        },
        {
            Name = "keeps the number of values",
            Level = "Strict",
            Expect = 'defersignal(Signal, "x", nil, 3, nil) gives the function exactly these 4 values',
            Fix = "Copy all values from the stack with the count from lua_gettop, and keep references to them until the call",
            Run = function(Test: Test)
                local Object, Record = Test:Make("BindableEvent"), Signals.Recorder()

                Object.Event:Connect(Record.Action)
                Test.Target(Object.Event, "x", nil, 3, nil)
                Test:Until(function(): boolean
                    return Record.Count > 0
                end)
                Test:Same(Record.Values, table.pack("x", nil, 3, nil), "the values that the function got")
            end,
        },
        {
            Name = "fires only the given signal",
            Level = "Strict",
            Expect = "the same event of a second instance does not fire",
            Fix = "Find the slot list from the instance and the event descriptor in the signal, not from the event name",
            Run = function(Test: Test)
                local First, Second = Test:Make("BindableEvent"), Test:Make("BindableEvent")
                local Record, Other = Signals.Recorder(), Signals.Recorder()

                First.Event:Connect(Record.Action)
                Second.Event:Connect(Other.Action)
                Test.Target(First.Event)
                Test:Until(function(): boolean
                    return Record.Count > 0
                end)
                Signals.Settle(Test)

                Test:Equal(Record.Count, 1, "the number of calls on the given instance")
                Test:Equal(Other.Count, 0, "the number of calls on the second instance")
            end,
        },
    },
}

return Definition
