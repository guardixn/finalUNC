local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"issignalhooked">

local function Block(): boolean
    return false
end

local function Listen(Test: Test): NumberValue
    local Object = Test:Make("NumberValue")

    Object.Changed:Connect(Signals.Recorder().Action)

    return Object
end

local Definition: Types.Definition = {
    Name = "issignalhooked",
    Category = "Signals",
    Tier = "Optional",
    Aliases = { "is_signal_hooked" },
    Lane = "Hooks",
    Purpose = "Tells you if hooksignal has a hook on a signal",
    Signature = "issignalhooked(Signal: RBXScriptSignal): boolean",
    Cases = {
        {
            Name = "is false without a hook",
            Level = "Core",
            Expect = "a signal that nobody hooked gives exactly false",
            Fix = "Push a boolean when your hook table has no entry for the signal. Do not return nil",
            Run = function(Test: Test)
                Test:False(Test.Target(Listen(Test).Changed), "the result for a signal without a hook")
                Signals.NeedHook(Test)
            end,
        },
        {
            Name = "is true with a hook",
            Level = "Core",
            Expect = "after hooksignal, a new read of the same signal gives exactly true",
            Fix = "Store the hook with the instance pointer and the event descriptor as the key. Each read of the event can give a new userdata, so its address is not a key",
            Run = function(Test: Test)
                local HookSignal, Object = Signals.NeedHook(Test), Listen(Test)

                Signals.Hook(Test, HookSignal, Test:Find("restoresignal"), Object.Changed, Block)
                Test:True(Test.Target(Object.Changed), "the result for a hooked signal")
            end,
        },
        {
            Name = "is false after restoresignal",
            Level = "Core",
            Expect = "the result is true with the hook and false after restoresignal",
            Fix = "Remove the entry from your hook table in restoresignal, also when the slots are already restored",
            Run = function(Test: Test)
                local HookSignal = Signals.NeedHook(Test)
                local RestoreSignal = Test:Need("restoresignal")
                local Object = Listen(Test)
                local Restore: () -> () = Signals.Hook(Test, HookSignal, RestoreSignal, Object.Changed, Block)

                Test:True(Test.Target(Object.Changed), "the result before restoresignal")
                Restore()
                Test:False(Test.Target(Object.Changed), "the result after restoresignal")
            end,
        },
        {
            Name = "sees only the hooked signal",
            Level = "Strict",
            Expect = "the same event of a second instance and a second event of this instance give false",
            Fix = "Use both parts of the key: the instance pointer and the event descriptor. One global flag is not enough",
            Run = function(Test: Test)
                local HookSignal = Signals.NeedHook(Test)
                local Object, Other = Listen(Test), Listen(Test)

                Object.AncestryChanged:Connect(Signals.Recorder().Action)
                Signals.Hook(Test, HookSignal, Test:Find("restoresignal"), Object.Changed, Block)

                Test:True(Test.Target(Object.Changed), "the result for the hooked signal")
                Test:False(Test.Target(Other.Changed), "the result for the same event of a second instance")
                Test:False(Test.Target(Object.AncestryChanged), "the result for a second event of the hooked instance")
            end,
        },
        {
            Name = "keeps other hooks after a restore",
            Level = "Strict",
            Expect = "with two hooked signals, restoresignal on one leaves the other one hooked",
            Fix = "Remove only the entry of the given signal. Do not clear the whole hook table",
            Run = function(Test: Test)
                local HookSignal = Signals.NeedHook(Test)
                local RestoreSignal = Test:Need("restoresignal")
                local First, Second = Listen(Test), Listen(Test)
                local Restore: () -> () = Signals.Hook(Test, HookSignal, RestoreSignal, First.Changed, Block)

                Signals.Hook(Test, HookSignal, RestoreSignal, Second.Changed, Block)
                Restore()

                Test:False(Test.Target(First.Changed), "the result for the restored signal")
                Test:True(Test.Target(Second.Changed), "the result for the signal that is still hooked")
            end,
        },
        {
            Name = "does not count a disabled connection as a hook",
            Level = "Strict",
            Expect = "a signal whose connection is disabled gives false",
            Fix = "Do not look for changed slots. Disable also changes a slot, so use a separate record for hooks",
            Run = function(Test: Test)
                local GetConnections, Object = Signals.NeedConnections(Test), Listen(Test)

                Signals.Only(Test, GetConnections, Object.Changed):Disable()
                Test:False(Test.Target(Object.Changed), "the result for a signal with a disabled connection")
            end,
        },
    },
}

return Definition
