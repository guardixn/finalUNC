local Signals = require("@finalUNC/Support/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getconnection">

local Definition: Types.Definition = {
    Name = "getconnection",
    Category = "Signals",
    Tier = "Extended",
    Aliases = { "get_connection" },
    Purpose = "Returns one Connection object of a signal by its position",
    Signature = "getconnection(Signal: RBXScriptSignal, Index: number): Connection?",
    Cases = {
        {
            Name = "gives the only connection at index 1",
            Level = "Core",
            Expect = "for a signal with one connection, index 1 gives an object with the connected function",
            Fix = "Return the same object that getconnections(Signal)[Index] gives. The first index is 1, not 0",
            Run = function(Test: Test)
                local Object, Record = Test:Make("NumberValue"), Signals.Recorder()

                Object.Changed:Connect(Record.Action)

                local Entry = Test:Differs(Test.Target(Object.Changed, 1), nil, "the return value for index 1")

                Test:Equal(Entry.Function, Record.Action, "Connection.Function")
            end,
        },
        {
            Name = "uses the index",
            Level = "Core",
            Expect = "for a signal with two connections, index 1 and index 2 give both functions, in any order",
            Fix = "Walk the slot list to the given position. Do not ignore the index",
            Run = function(Test: Test)
                local Object = Test:Make("NumberValue")
                local First, Second = Signals.Recorder(), Signals.Recorder()

                Object.Changed:Connect(First.Action)
                Object.Changed:Connect(Second.Action)

                local Functions: { any } = {}

                for Index: number = 1, 2 do
                    local Entry = Test.Target(Object.Changed, Index)

                    Test:Differs(Entry, nil, `the return value for index {Index}`)
                    table.insert(Functions, Entry.Function)
                end

                Test:Contains(Functions, First.Action, "the functions at index 1 and 2")
                Test:Contains(Functions, Second.Action, "the functions at index 1 and 2")
            end,
        },
        {
            Name = "gives nothing for an index after the last one",
            Level = "Strict",
            Expect = "nil or an error for index 2 of a signal with one connection",
            Fix = "Stop at the end of the slot list and push nil. Do not read a slot after the last one",
            Run = function(Test: Test)
                local Object = Test:Make("NumberValue")

                Object.Changed:Connect(Signals.Recorder().Action)
                Test:Differs(Test.Target(Object.Changed, 1), nil, "the return value for index 1")

                local Success: boolean, Entry: any = pcall(Test.Target, Object.Changed, 2)

                Test:Equal(Success and Entry or nil, nil, "the return value for index 2")
            end,
        },
        {
            Name = "the object controls the connection",
            Level = "Strict",
            Expect = "Disable on the object stops real events for the function",
            Fix = "Return a full Connection object with a pointer to the slot, not a table with copied fields",
            Run = function(Test: Test)
                local Object = Test:Make("NumberValue")
                local First, Second = Signals.Recorder(), Signals.Recorder()

                Object.Changed:Connect(First.Action)

                local Entry = Test:Differs(Test.Target(Object.Changed, 1), nil, "the return value for index 1")

                Object.Changed:Connect(Second.Action)
                Entry:Disable()
                Object.Value = 1
                Signals.Settle(Test)

                Test:Equal(First.Count, 0, "the number of calls of the disabled function")
                Test:Equal(Second.Count, 1, "the number of calls of the other function")
            end,
        },
    },
}

return Definition
