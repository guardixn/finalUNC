local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"enableconnection">

local Definition: Types.Definition = {
    Name = "enableconnection",
    Category = "Signals",
    Tier = "Optional",
    Purpose = "Starts events again for a connection that was disabled",
    Signature = "enableconnection(Connection: Connection): ()",
    Cases = {
        {
            Name = "starts events again",
            Level = "Core",
            Expect = "a disabled connection gets the next real event one time, with the event value",
            Fix = "Write the original call back to the slot that disableconnection changed. Do not connect the function a second time",
            Run = function(Test: Test)
                local Link = Signals.Link(Test)

                Signals.Disable(Test, Link)
                Signals.Call(Test, "enableconnection", Test.Target, Link)

                local Value: number = Values.RandomNumber()

                Link.Object.Value = Value
                Signals.Settle(Test)

                Test:Equal(Link.Record.Count, 1, "the number of calls for one event after enableconnection")
                Test:Equal(Link.Record.Values[1], Value, "the value that the function got")
            end,
        },
        {
            Name = "undoes two disable calls",
            Level = "Strict",
            Expect = "one enableconnection call is enough after two disable calls",
            Fix = "The state is a flag, not a counter. The second disable call must not save the replaced call as the original",
            Run = function(Test: Test)
                local Link = Signals.Link(Test)

                Signals.Disable(Test, Link)
                Signals.Disable(Test, Link)
                Signals.Call(Test, "enableconnection", Test.Target, Link)
                Link.Object.Value += 1
                Signals.Settle(Test)
                Test:Equal(Link.Record.Count, 1, "the number of calls for one event")
            end,
        },
        {
            Name = "changes nothing for an enabled connection",
            Level = "Strict",
            Expect = "a connection that was never disabled still runs one time for each event",
            Fix = "Do nothing when the slot has no saved call. Without this check, you write a null pointer or add a second call",
            Run = function(Test: Test)
                local Link = Signals.Link(Test)

                Signals.Call(Test, "enableconnection on an enabled connection", Test.Target, Link)
                Link.Object.Value = 1
                Signals.Settle(Test)
                Test:Equal(Link.Record.Count, 1, "the number of calls for one event")
            end,
        },
    },
}

return Definition
