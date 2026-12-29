local Lobby = require("@finalUNC/Support/Lobby")
local Signals = require("@finalUNC/Support/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"iswaitingconnection">

local Definition: Types.Definition = {
    Name = "iswaitingconnection",
    Category = "Signals",
    Tier = "Extended",
    Aliases = { "is_waiting_connection" },
    Purpose = "Tells you if a connection belongs to a thread that waits in Signal:Wait()",
    Signature = "iswaitingconnection(Connection: Connection): boolean",
    Cases = {
        {
            Name = "is true for a waiting thread",
            Level = "Core",
            Expect = "the entry of a thread in Signal:Wait() gives exactly true, and the thread still wakes up",
            Fix = "Signal:Wait() makes its own slot type. Compare the type of the slot with that type",
            Run = function(Test: Test)
                local GetConnections, Object = Signals.NeedEntry(Test), Test:Make("NumberValue")
                local Got: any = nil

                task.spawn(function()
                    Got = Object.Changed:Wait()
                end)

                local Entry = Signals.Only(Test, GetConnections, Object.Changed)

                Test:True(Test.Target(Entry), "the result for a waiting thread")
                Object.Value = 3
                Signals.Settle(Test)
                Test:Equal(Got, 3, "the value that Wait returned")
            end,
        },
        {
            Name = "is true for a waiting game script",
            Level = "Strict",
            Expect = "in the lobby, the entry of the script Signals, which waits in Signal:Wait(), gives exactly true",
            Fix = "Look only at the type of the slot. The answer is the same for each thread of the Luau state, not only for your own threads",
            Run = function(Test: Test)
                local Path: string, What: string = "Objects.Signals.Waiting", "a game script that waits for a signal"
                local GetConnections, Waiting = Signals.NeedEntry(Test), Lobby.NeedFixture(Test, "Shared", Path, What)

                Test:True(
                    Test.Target(Signals.Only(Test, GetConnections, Waiting.Event)),
                    "the result for the waiting game script"
                )
            end,
        },
        {
            Name = "is false for Connect",
            Level = "Core",
            Expect = "a connection from Signal:Connect() gives exactly false",
            Fix = "Return a boolean for each connection. Do not return true for each Luau slot",
            Run = function(Test: Test)
                local Link = Signals.Link(Test)
                local Result = Signals.Call(Test, "iswaitingconnection on a normal connection", Test.Target, Link)

                Test:False(Result, "the result for a connection from Connect")
                Signals.NeedEntry(Test)
            end,
        },
        {
            Name = "is false for Once",
            Level = "Strict",
            Expect = "a connection from Signal:Once() gives exactly false",
            Fix = "Once and Wait both end after one event, so do not use the flag for one event. Look at the slot type",
            Run = function(Test: Test)
                local GetConnections, Object = Signals.NeedConnections(Test), Test:Make("NumberValue")
                local Native: RBXScriptConnection = Object.Changed:Once(Signals.Recorder().Action)
                local Link: any = {
                    Native = Native,
                    Entry = Signals.Only(Test, GetConnections, Object.Changed),
                }

                local Result = Signals.Call(Test, "iswaitingconnection on a Once connection", Test.Target, Link)

                Test:False(Result, "the result for a connection from Once")
            end,
        },
    },
}

return Definition
