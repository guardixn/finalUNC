local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isconnectionenabled">

local Definition: Types.Definition = {
    Name = "isconnectionenabled",
    Category = "Signals",
    Tier = "Optional",
    Aliases = { "is_connection_enabled" },
    Purpose = "Tells you if a connection receives events",
    Signature = "isconnectionenabled(Connection: Connection): boolean",
    Cases = {
        {
            Name = "follows the state of the connection",
            Level = "Core",
            Expect = "exactly true for a new connection, and exactly false after a function of the executor disabled it, although it is still connected",
            Fix = "Read the state that Disable changes and push a boolean. The connected flag of the slot stays set, so it is the wrong flag",
            Run = function(Test: Test)
                local Link = Signals.Link(Test)
                local Before = Signals.Call(Test, "isconnectionenabled on a new connection", Test.Target, Link)

                Test:True(Before, "the result for a new connection")
                Signals.Disable(Test, Link)

                local After = Signals.Call(Test, "isconnectionenabled after a disable", Test.Target, Link)

                Test:False(After, "the result for a disabled connection")
            end,
        },
        {
            Name = "looks at one connection only",
            Level = "Strict",
            Expect = "when one connection is disabled, the connection of a second instance still gives true",
            Fix = "Keep the state for each slot pointer. Do not keep one state for the event or for the class",
            Run = function(Test: Test)
                local First, Second = Signals.Link(Test), Signals.Link(Test)

                Signals.Disable(Test, First)

                local A = Signals.Call(Test, "isconnectionenabled on the disabled connection", Test.Target, First)
                local B = Signals.Call(Test, "isconnectionenabled on the other connection", Test.Target, Second)

                Test:False(A, "the result for the disabled connection")
                Test:True(B, "the result for the other connection")
            end,
        },
    },
}

return Definition
