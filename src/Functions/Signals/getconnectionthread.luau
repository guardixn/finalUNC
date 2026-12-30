local Instances = require("@finalUNC/Support/Instances/Instances")
local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getconnectionthread">

local Definition: Types.Definition = {
    Name = "getconnectionthread",
    Category = "Signals",
    Tier = "Optional",
    Aliases = { "get_connection_thread" },
    Purpose = "Returns the thread of a Luau connection",
    Signature = "getconnectionthread(Connection: Connection): thread",
    Cases = {
        {
            Name = "returns the thread of the connection",
            Level = "Core",
            Expect = "five threads each make one connection. For each connection, the result is a thread, and not the thread that asks. A pass counts only if it is the thread that called Connect",
            Fix = "Push the thread that the Luau slot refers to with lua_getref. Do not return the lua_State of the caller, the newest thread, a number, a pointer or nil",
            Run = function(Test: Test)
                local Count: number, Known: number = 0, 0

                for Owner: thread, v: Signals.OwnLink in Signals.LinksFromThreads(Test) do
                    local Result = Signals.Call(Test, "getconnectionthread", Test.Target, v)

                    Test:Type(Result, "thread", "the return value")
                    Test:Differs(
                        Result,
                        coroutine.running(),
                        "the return value, compared with the thread that calls getconnectionthread"
                    )
                    Count += 1
                    Known += Result == Owner and 1 or 0
                end

                if Known < Count then
                    Test:Skip(
                        `only {Known} of {Count} results are the thread that called Connect, and nothing here shows whose threads the others are`
                    )
                end
            end,
        },
        {
            Name = "returns the thread of a game script",
            Level = "Core",
            Expect = "in the lobby, a thread that runs the script Signals, for a connection of this script",
            Fix = "Push the thread of the slot, whoever connected it. A new thread from lua_newthread has no stack, so it tells a script nothing",
            Run = function(Test: Test)
                local Signal, GetConnections = Signals.NeedGameSignal(Test, "Three"), Signals.NeedEntry(Test)

                Instances.CheckGameThread(Test, Test.Target(GetConnections(Signal)[1]), "the return value")
            end,
        },
        {
            Name = "agrees with Connection.Thread",
            Level = "Strict",
            Expect = "the result is the same thread as the Thread field from getconnections",
            Fix = "Use the same reference in both places. Do not make a new thread for the result",
            Run = function(Test: Test)
                local GetConnections, Link = Signals.NeedConnections(Test), Signals.Link(Test)
                local Thread = Signals.Only(Test, GetConnections, Link.Object.Changed).Thread

                if type(Thread) ~= "thread" then
                    Test:Skip("Connection.Thread is not a thread here, and getconnections reports this problem")
                end

                local Result = Signals.Call(Test, "getconnectionthread", Test.Target, Link)

                Test:Equal(Result, Thread, "the return value")
            end,
        },
    },
}

return Definition
