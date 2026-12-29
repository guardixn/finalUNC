local Signals = require("@finalUNC/Support/Signals")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

type Test = Types.TestOf<"cfiresignal">

local Definition: Types.Definition = {
    Name = "cfiresignal",
    Category = "Signals",
    Tier = "Extended",
    Aliases = { "c_fire_signal" },
    Lane = "Listener",
    Purpose = "Fires a signal through the engine, so engine connections and CoreScript connections also run",
    Signature = "cfiresignal(Signal: RBXScriptSignal, ...: any): ()",
    Cases = {
        {
            Name = "runs each connected function once",
            Level = "Core",
            Expect = "cfiresignal(NumberValue.Changed, Number) with a random number runs both connected functions one time with this number",
            Fix = "Convert the values to the types in the event signature and call the fire function of the event descriptor with the instance",
            Run = function(Test: Test)
                local Object = Test:Make("NumberValue")
                local First, Second, Value: number = Signals.Recorder(), Signals.Recorder(), Values.RandomNumber()

                Object.Changed:Connect(First.Action)
                Object.Changed:Connect(Second.Action)
                Test.Target(Object.Changed, Value)
                Signals.Settle(Test)

                for Name: string, v: any in { first = First, second = Second } do
                    Test:Equal(v.Count, 1, `the number of calls of the {Name} function`)
                    Test:Equal(v.Values[1], Value, `the value that the {Name} function got`)
                end
            end,
        },
        {
            Name = "runs the function of a game script",
            Level = "Core",
            Expect = "in the lobby, a private function of the script Vault runs one time for each call. The server picks how often this check calls cfiresignal, and compares the count",
            Fix = "Fire the event descriptor of the engine. It calls each slot of the signal, whoever connected it",
            Run = function(Test: Test)
                Signals.CheckListener(Test, Test.Target)
            end,
        },
        {
            Name = "passes an Instance",
            Level = "Strict",
            Expect = "cfiresignal(Folder.ChildAdded, Object) gives the function the same Instance",
            Fix = "Put a shared pointer to the instance in the engine value. The event code then pushes the normal userdata for that instance",
            Run = function(Test: Test)
                local Object, Child = Test:Make("Folder"), Test:Make("Folder")
                local Record = Signals.Recorder()

                Object.ChildAdded:Connect(Record.Action)
                Test.Target(Object.ChildAdded, Child)
                Test:Until(function(): boolean
                    return Record.Count > 0
                end)
                Signals.Settle(Test)

                Test:Equal(Record.Count, 1, "the number of calls of the connected function")
                Test:Equal(Record.Values[1], Child, "the Instance that the function got")
            end,
        },
        {
            Name = "converts the values as the engine does",
            Level = "Strict",
            Expect = "a table that goes through BindableEvent.Event arrives as a copy with the same content, because the engine converts it",
            Fix = "Convert the values to engine values and fire the event descriptor. If the same table arrives, the function is only a second name for firesignal, and engine connections get nothing",
            Run = function(Test: Test)
                local Object, Record = Test:Make("BindableEvent"), Signals.Recorder()
                local Value: { [string]: string } = {
                    Text = Test:Random(),
                }

                Object.Event:Connect(Record.Action)
                Test.Target(Object.Event, Value)
                Test:Until(function(): boolean
                    return Record.Count > 0
                end)

                local Got = Test:Type(Record.Values[1], "table", "the value that the function got")

                Test:Equal(Got.Text, Value.Text, "the content of the table")
                Test:False(Got == Value, "the table is the same object as that of the caller")
            end,
        },
        {
            Name = "changes nothing else",
            Level = "Strict",
            Expect = "NumberValue.Value stays 0, and the event of a second instance does not fire",
            Fix = "Fire the event only, for the instance in the signal userdata. Do not set the property",
            Run = function(Test: Test)
                local First, Second = Test:Make("NumberValue"), Test:Make("NumberValue")
                local Record, Other = Signals.Recorder(), Signals.Recorder()

                First.Changed:Connect(Record.Action)
                Second.Changed:Connect(Other.Action)
                Test.Target(First.Changed, 5)
                Signals.Settle(Test)

                Test:Equal(Record.Count, 1, "the number of calls on the given instance")
                Test:Equal(Other.Count, 0, "the number of calls on the second instance")
                Test:Equal(First.Value, 0, "NumberValue.Value after cfiresignal")
            end,
        },
        {
            Name = "does not pass a value of a wrong type",
            Level = "Strict",
            OptIn = "Crash",
            Expect = 'cfiresignal(Folder.ChildAdded, "text") raises an error, or the function does not get the text',
            Fix = "Check the type of each value against the event signature before you call the engine. The engine reads a string as an Instance pointer and can crash",
            Run = function(Test: Test)
                local Object, Record = Test:Make("Folder"), Signals.Recorder()

                Object.ChildAdded:Connect(Record.Action)
                pcall(Test.Target, Object.ChildAdded, "text")
                Signals.Settle(Test)
                Test:Differs(Record.Values[1], "text", "the value that the function got")
            end,
        },
    },
}

return Definition
