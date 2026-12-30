local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"setconnectionenabled">

local Definition: Types.Definition = {
    Name = "setconnectionenabled",
    Category = "Signals",
    Tier = "Optional",
    Aliases = { "set_connection_enabled" },
    Purpose = "Turns a connection off or on without disconnecting it",
    Signature = "setconnectionenabled(Connection: Connection, Enable: boolean): ()",
    Cases = {
        {
            Name = "false stops events",
            Level = "Core",
            Expect = "a real event does not run the function of this connection, and still runs a second function. RBXScriptConnection.Connected stays true",
            Fix = "Mark this one slot so that the signal skips its call. Do not change the other slots, and do not disconnect the slot. A disabled connection is still a connection",
            Run = function(Test: Test)
                local Link, Other = Signals.Link(Test), Signals.Recorder()

                Link.Object.Changed:Connect(Other.Action)
                Signals.Call(Test, "setconnectionenabled with false", Test.Target, Link, false)
                Link.Object.Value = 1
                Signals.Settle(Test)

                Test:Equal(Link.Record.Count, 0, "the number of calls of the disabled function")
                Test:Equal(Other.Count, 1, "the number of calls of the second function")
                Test:True(Link.Native.Connected, "RBXScriptConnection.Connected after the call")
            end,
        },
        {
            Name = "true starts events again",
            Level = "Core",
            Expect = "after false and then true, one real event runs the function one time with the event value",
            Fix = "Read the second argument. true must write the original call back to the slot, and must not connect the function again",
            Run = function(Test: Test)
                local Link = Signals.Link(Test)

                Signals.Call(Test, "setconnectionenabled with false", Test.Target, Link, false)
                Link.Object.Value = 1
                Signals.Settle(Test)

                local Before: number = Link.Record.Count

                Signals.Call(Test, "setconnectionenabled with true", Test.Target, Link, true)
                Link.Object.Value = 2
                Signals.Settle(Test)

                Test:Equal(Before, 0, "the number of calls while the connection was disabled")
                Test:Equal(Link.Record.Count, 1, "the number of calls after one event with the enabled connection")
                Test:Equal(Link.Record.Values[1], 2, "the value that the function got")
            end,
        },
        {
            Name = "one true undoes two false calls",
            Level = "Strict",
            Expect = "after false, false and true, a real event runs the function",
            Fix = "The state is a flag, not a counter and not a toggle. The second false must not save the replaced call as the original",
            Run = function(Test: Test)
                local Link = Signals.Link(Test)

                Signals.Call(Test, "the first setconnectionenabled with false", Test.Target, Link, false)
                Signals.Call(Test, "the second setconnectionenabled with false", Test.Target, Link, false)
                Link.Object.Value = 1
                Signals.Settle(Test)
                Test:Equal(Link.Record.Count, 0, "the number of calls after two calls with false")

                Signals.Call(Test, "setconnectionenabled with true", Test.Target, Link, true)
                Link.Object.Value = 2
                Signals.Settle(Test)
                Test:Equal(Link.Record.Count, 1, "the number of calls after one call with true")
            end,
        },
    },
}

return Definition
