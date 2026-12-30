local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"geteventmember">

local Definition: Types.Definition = {
    Name = "geteventmember",
    Category = "Signals",
    Tier = "Optional",
    Aliases = { "get_event_member" },
    Purpose = "Returns the signal of any event of an Instance by its name, also of a protected or hidden event",
    Signature = "geteventmember(Object: Instance, EventName: string): RBXScriptSignal",
    Cases = {
        {
            Name = "returns a signal",
            Level = "Core",
            Expect = "the ChildAdded event of a Folder gives an RBXScriptSignal",
            Fix = "Find the event descriptor by its name in the class and its base classes. Instance owns ChildAdded, not Folder. Then push a signal userdata",
            Run = function(Test: Test)
                local Signal = Test.Target(Test:Make("Folder"), "ChildAdded")

                Test:Type(Signal, "RBXScriptSignal", "the return value for ChildAdded")
            end,
        },
        {
            Name = "the signal works",
            Level = "Core",
            Expect = "a function that is connected to the signal runs one time when the Folder gets a child",
            Fix = "Put the instance pointer and the event descriptor in the signal userdata, as the normal index does",
            Run = function(Test: Test)
                local Object, Child = Test:Make("Folder"), Test:Make("Folder")
                local Record = Signals.Recorder()

                Test.Target(Object, "ChildAdded"):Connect(Record.Action)
                Child.Parent = Object
                Test:Until(function(): boolean
                    return Record.Count > 0
                end)
                Signals.Settle(Test)

                Test:Equal(Record.Count, 1, "the number of calls of the connected function")
                Test:Equal(Record.Values[1], Child, "the Instance that the function got")
            end,
        },
        {
            Name = "belongs to the given instance",
            Level = "Strict",
            Expect = "a child of a second Folder does not run the function",
            Fix = "Use the instance from the first argument. Do not cache one signal for the event name",
            Run = function(Test: Test)
                local First, Second = Test:Make("Folder"), Test:Make("Folder")
                local Record, Other = Signals.Recorder(), Signals.Recorder()

                Test.Target(First, "ChildAdded"):Connect(Record.Action)
                Test.Target(Second, "ChildAdded"):Connect(Other.Action)
                Test:Make("Folder", {
                    Parent = Second,
                })
                Test:Until(function(): boolean
                    return Other.Count > 0
                end)
                Signals.Settle(Test)

                Test:Equal(Other.Count, 1, "the number of calls for the Folder that got a child")
                Test:Equal(Record.Count, 0, "the number of calls for the first Folder")
            end,
        },
        {
            Name = "returns a protected event",
            Level = "Strict",
            Expect = "ClickDetector.MouseActionReplicated gives an RBXScriptSignal",
            Fix = "Skip the security check of the event descriptor, and do not filter hidden events",
            Run = function(Test: Test)
                local Signal = Test.Target(Test:Make("ClickDetector"), "MouseActionReplicated")

                Test:Type(Signal, "RBXScriptSignal", "the return value for MouseActionReplicated")
            end,
        },
        {
            Name = "finds each event by its name",
            Level = "Strict",
            Expect = "for five random events of random classes, the result is equal (==) to the signal that a normal index gives",
            Fix = "Compare the full name with the event descriptors of the class and its base classes. Do not keep a list with a few names",
            Run = function(Test: Test)
                for _, v: Signals.RandomEvent in Signals.RandomEvents(Test, 5) do
                    Test:Equal(Test.Target(v.Object, v.Event), v.Signal, `the signal {v.Name}`)
                end
            end,
        },
    },
}

return Definition
