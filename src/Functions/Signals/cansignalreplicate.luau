local Instances = require("@finalUNC/Support/Instances")
local Signals = require("@finalUNC/Support/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"cansignalreplicate">

local Definition: Types.Definition = {
    Name = "cansignalreplicate",
    Category = "Signals",
    Tier = "Extended",
    Aliases = { "can_signal_replicate", "issignalreplicateable", "is_signal_replicateable" },
    Lane = "Testbed",
    Purpose = "Tells you if replicatesignal can send a signal to the server",
    Signature = "cansignalreplicate(Signal: RBXScriptSignal): boolean",
    Cases = {
        {
            Name = "is true for a signal that replicates",
            Level = "Core",
            Expect = "Frame.MouseWheelForward gives exactly true",
            Fix = "Read the replication flag from the event descriptor. GuiObject owns this event, so a table with the key Frame.MouseWheelForward does not have it",
            Run = function(Test: Test)
                Test:True(Test.Target(Signals.Wheel(Test)), "the result for Frame.MouseWheelForward")
                Signals.NeedReplication(Test)
            end,
        },
        {
            Name = "is false for a local signal",
            Level = "Core",
            Expect = "Folder.ChildAdded, Part.Touched and TextButton.Activated give exactly false. Another event with the name Activated, that of Tool, can replicate",
            Fix = "Return a boolean for each signal. Return false when the descriptor does not allow client to server replication, not nil and not an error. Do not look up only the name of the event",
            Run = function(Test: Test)
                Test:False(Test.Target(Test:Make("Folder").ChildAdded), "the result for Folder.ChildAdded")
                Test:False(Test.Target(Test:Make("Part").Touched), "the result for Part.Touched")
                Test:False(Test.Target(Test:Make("TextButton").Activated), "the result for TextButton.Activated")
                Signals.NeedReplication(Test)
            end,
        },
        {
            Name = "is true for a button click",
            Level = "Strict",
            Expect = "TextButton.MouseButton1Click gives exactly true",
            Fix = "This event belongs to GuiButton. Search the base classes too, and include events without parameters",
            Run = function(Test: Test)
                local Object = Test:Make("TextButton", {
                    Parent = Signals.Frame(Test),
                })

                Test:True(Test.Target(Object.MouseButton1Click), "the result for TextButton.MouseButton1Click")
            end,
        },
        {
            Name = "is false for script and frame events",
            Level = "Strict",
            Expect = "BindableEvent.Event, NumberValue.Changed and RunService.Heartbeat give exactly false",
            Fix = "Do not return true for all events that a script can use. These events exist only on the client",
            Run = function(Test: Test)
                Test:False(Test.Target(Test:Make("BindableEvent").Event), "the result for BindableEvent.Event")
                Test:False(Test.Target(Test:Make("NumberValue").Changed), "the result for NumberValue.Changed")
                Test:False(
                    Test.Target(Instances.Service(Test, "RunService").Heartbeat),
                    "the result for RunService.Heartbeat"
                )
            end,
        },
        {
            Name = "does not fire the signal",
            Level = "Strict",
            Expect = "a function that is connected to the same signal does not run",
            Fix = "Only read the event descriptor. Do not try the replication to see if it raises an error",
            Run = function(Test: Test)
                local Object, Record = Signals.Frame(Test), Signals.Recorder()

                Object.MouseWheelForward:Connect(Record.Action)
                Test:Type(Test.Target(Object.MouseWheelForward), "boolean", "the return value")
                Signals.Settle(Test)
                Test:Equal(Record.Count, 0, "the number of calls of the connected function")
            end,
        },
        {
            Name = "agrees with replicatesignal",
            Level = "Strict",
            Expect = "Folder.ChildAdded gives false here, and replicatesignal raises an error for it",
            Fix = "Use the same check in both functions, so that a script can trust the answer",
            Run = function(Test: Test)
                local Replicate = Test:Need("replicatesignal")
                local Object = Test:Make("Folder")

                Test:False(Test.Target(Object.ChildAdded), "the result for Folder.ChildAdded")
                Test:Rejects("replicatesignal with Folder.ChildAdded", Replicate, Object.ChildAdded, Object)
            end,
        },
    },
}

return Definition
