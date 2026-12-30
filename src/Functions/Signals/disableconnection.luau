local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"disableconnection">

local Definition: Types.Definition = {
    Name = "disableconnection",
    Category = "Signals",
    Tier = "Optional",
    Purpose = "Stops events for one connection without disconnecting it",
    Signature = "disableconnection(Connection: Connection): ()",
    Cases = {
        {
            Name = "stops events for this connection",
            Level = "Core",
            Expect = "a real event does not run the disabled function, and still runs a second function. RBXScriptConnection.Connected stays true",
            Fix = "Mark this one slot so that the signal skips its call. Do not change the other slots, and do not disconnect the slot, because enableconnection must be able to undo the change",
            Run = function(Test: Test)
                local Link, Other = Signals.Link(Test), Signals.Recorder()

                Link.Object.Changed:Connect(Other.Action)
                Signals.Call(Test, "disableconnection", Test.Target, Link)
                Link.Object.Value = 1
                Signals.Settle(Test)

                Test:Equal(Link.Record.Count, 0, "the number of calls of the disabled function")
                Test:Equal(Other.Count, 1, "the number of calls of the second function")
                Test:True(Link.Native.Connected, "RBXScriptConnection.Connected after disableconnection")
            end,
        },
        {
            Name = "a second call changes nothing",
            Level = "Strict",
            Expect = "after two calls, the connection is still disabled",
            Fix = "Set the state, do not toggle it",
            Run = function(Test: Test)
                local Link = Signals.Link(Test)

                Signals.Call(Test, "the first disableconnection call", Test.Target, Link)
                Signals.Call(Test, "the second disableconnection call", Test.Target, Link)
                Link.Object.Value = 1
                Signals.Settle(Test)
                Test:Equal(Link.Record.Count, 0, "the number of calls after two disableconnection calls")
            end,
        },
    },
}

return Definition
