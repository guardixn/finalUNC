local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getconnectionfunction">

local Definition: Types.Definition = {
    Name = "getconnectionfunction",
    Category = "Signals",
    Tier = "Optional",
    Aliases = { "get_connection_function" },
    Purpose = "Returns the function that a script gave to Connect",
    Signature = "getconnectionfunction(Connection: Connection, ReturnRaw: boolean?): any",
    Cases = {
        {
            Name = "returns the connected function",
            Level = "Core",
            Expect = "the result is the same function object that the script gave to Connect",
            Fix = "Push the closure from the registry reference in the slot with lua_getref. Do not return a clone or a wrapper",
            Run = function(Test: Test)
                local Link = Signals.Link(Test)
                local Result = Signals.Call(Test, "getconnectionfunction", Test.Target, Link)

                Test:Equal(Result, Link.Record.Action, "the return value")
            end,
        },
        {
            Name = "separates two connections",
            Level = "Strict",
            Expect = "the connections of two instances give their own functions",
            Fix = "Read the reference of the given slot. Do not return the first or the last function of the event",
            Run = function(Test: Test)
                local First, Second = Signals.Link(Test), Signals.Link(Test)
                local A = Signals.Call(Test, "getconnectionfunction on the first connection", Test.Target, First)
                local B = Signals.Call(Test, "getconnectionfunction on the second connection", Test.Target, Second)

                Test:Equal(A, First.Record.Action, "the function of the first connection")
                Test:Equal(B, Second.Record.Action, "the function of the second connection")
            end,
        },
        {
            Name = "returns a connected C function",
            Level = "Strict",
            Expect = "a connection from Connect(print) gives print",
            Fix = "Accept each function type. Do not test the closure with isLfunction before you push it",
            Run = function(Test: Test)
                local Link = Signals.Link(Test, print)
                local Result = Signals.Call(Test, "getconnectionfunction on Connect(print)", Test.Target, Link)

                Test:Equal(Result, print, "the return value")
            end,
        },
    },
}

return Definition
