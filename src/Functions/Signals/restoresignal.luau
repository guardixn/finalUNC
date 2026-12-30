local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"restoresignal">

type Hooked = {
    Object: NumberValue,
    Record: Signals.Recorder,
    Hook: Signals.Recorder,
    Restore: () -> (),
    HookSignal: ExecutorTypes.Of<"hooksignal">,
}

local function Hooked(Test: Test): Hooked
    local HookSignal, Object = Signals.NeedHook(Test), Test:Make("NumberValue")
    local Record, Hook = Signals.Recorder(), Signals.Recorder()

    Object.Changed:Connect(Record.Action)

    local Restore: () -> () = Signals.Hook(Test, HookSignal, Test.Target, Object.Changed, function(...: any): boolean
        Hook.Action(...)

        return false
    end)

    return {
        Object = Object,
        Record = Record,
        Hook = Hook,
        Restore = Restore,
        HookSignal = HookSignal,
    }
end

local Definition: Types.Definition = {
    Name = "restoresignal",
    Category = "Signals",
    Tier = "Optional",
    Aliases = { "restore_signal", "unhooksignal" },
    Lane = "Hooks",
    Purpose = "Removes the hook that hooksignal put on a signal",
    Signature = "restoresignal(Signal: RBXScriptSignal): ()",
    Cases = {
        {
            Name = "stops the hook",
            Level = "Core",
            Expect = "the hook runs for the event before restoresignal and not for the event after it",
            Fix = "Write the original call back to each slot that hooksignal replaced, then drop the entry of the signal",
            Run = function(Test: Test)
                local Link = Hooked(Test)

                Link.Object.Value = 5
                Signals.Settle(Test)
                Test:Equal(Link.Hook.Count, 1, "the number of hook calls before restoresignal")

                Link.Restore()
                Link.Object.Value = 6
                Signals.Settle(Test)
                Test:Equal(Link.Hook.Count, 1, "the number of hook calls after a second event")
            end,
        },
        {
            Name = "starts the original connection again",
            Level = "Core",
            Expect = "one event after restoresignal runs the connected function one time with the event value",
            Fix = "If hooksignal disables the original connections, enable them again here. Also remove your own helper connection, or the function runs two times",
            Run = function(Test: Test)
                local Link = Hooked(Test)

                Link.Object.Value = 5
                Signals.Settle(Test)

                local Before: number = Link.Record.Count

                Link.Restore()
                Link.Object.Value = 6
                Signals.Settle(Test)

                Test:Equal(Link.Record.Count - Before, 1, "the number of calls for one event after restoresignal")
                Test:Equal(Link.Record.Values[1], 6, "the value that the connected function got")
            end,
        },
        {
            Name = "leaves the connection list as it was",
            Level = "Strict",
            Expect = "getconnections gives one entry with the original function and Enabled == true",
            Fix = "Remove each connection that hooksignal added, and set each slot that it disabled back to its old state",
            Run = function(Test: Test)
                local GetConnections, Link = Signals.NeedConnections(Test), Hooked(Test)

                Link.Restore()

                local Entry = Signals.Only(Test, GetConnections, Link.Object.Changed)

                Test:Equal(Entry.Function, Link.Record.Action, "Connection.Function after restoresignal")
                Test:True(Entry.Enabled, "Connection.Enabled after restoresignal")
            end,
        },
        {
            Name = "restores only the given signal",
            Level = "Strict",
            Expect = "the hook on a second instance still blocks its connection",
            Fix = "Find the hook with the instance pointer and the event descriptor. Do not restore all hooks at one time",
            Run = function(Test: Test)
                local First, Second = Hooked(Test), Hooked(Test)

                First.Restore()
                First.Object.Value = 5
                Second.Object.Value = 5
                Signals.Settle(Test)

                Test:Equal(First.Record.Count, 1, "the number of calls on the restored signal")
                Test:Equal(Second.Hook.Count, 1, "the number of hook calls on the signal that is still hooked")
                Test:Equal(Second.Record.Count, 0, "the number of calls on the signal that is still hooked")
            end,
        },
        {
            Name = "allows a new hook",
            Level = "Strict",
            Expect = "after restoresignal, a second hooksignal call works and the old hook stays silent",
            Fix = "Clear all data of the old hook. If hooksignal finds an old entry, it must not reuse the old function",
            Run = function(Test: Test)
                local Link, Hook = Hooked(Test), Signals.Recorder()

                Link.Restore()
                Signals.Hook(Test, Link.HookSignal, Test.Target, Link.Object.Changed, function(...: any): boolean
                    Hook.Action(...)

                    return false
                end)
                Link.Object.Value = 5
                Signals.Settle(Test)

                Test:Equal(Hook.Count, 1, "the number of calls of the new hook")
                Test:Equal(Link.Hook.Count, 0, "the number of calls of the old hook")
                Test:Equal(Link.Record.Count, 0, "the number of calls of the blocked function")
            end,
        },
    },
}

return Definition
