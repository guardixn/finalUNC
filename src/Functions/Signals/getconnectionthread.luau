local Lobby = require("@finalUNC/Support/Lobby")
local Signals = require("@finalUNC/Support/Signals")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Witness")

type Test = Types.TestOf<"getconnectionthread">

local Definition: Types.Definition = {
    Name = "getconnectionthread",
    Category = "Signals",
    Tier = "Extended",
    Aliases = { "get_connection_thread" },
    Purpose = "Returns the thread of a Luau connection",
    Signature = "getconnectionthread(Connection: Connection): thread",
    Cases = {
        {
            Name = "returns the thread of the connection",
            Level = "Core",
            Expect = "a thread for a connection that another thread made. It is not the thread that asks",
            Fix = "Push the thread that the Luau slot refers to with lua_getref. Do not return the lua_State of the caller, a number, a pointer or nil",
            Run = function(Test: Test)
                local Link = Signals.LinkFromThread(Test)
                local Result = Signals.Call(Test, "getconnectionthread", Test.Target, Link)

                Test:Type(Result, "thread", "the return value")
                Test:Differs(
                    Result,
                    coroutine.running(),
                    "the return value, compared with the thread that calls getconnectionthread"
                )

                if Result ~= Link.Thread then
                    Test:Skip("this is not the thread that called Connect, and nothing here shows whose thread it is")
                end
            end,
        },
        {
            Name = "returns the thread of a game script",
            Level = "Core",
            Expect = "in the lobby, a thread that runs the script Signals, for a connection of this script",
            Fix = "Push the thread of the slot, whoever connected it. A new thread from lua_newthread has no stack, so it tells a script nothing",
            Run = function(Test: Test)
                local Three =
                    Lobby.NeedFixture(Test, "Shared", "Objects.Signals.Three", "known connections of a game script")
                local GetConnections, Game = Signals.NeedEntry(Test), Witness.Game(Test)
                local Thread = Test:Type(Test.Target(GetConnections(Three.Event)[1]), "thread", "the return value")
                local Stack: { string } = Witness.Stack(Game, Thread)

                Test:Differs(
                    Thread,
                    coroutine.running(),
                    "the return value, compared with the thread that calls getconnectionthread"
                )

                if #Stack == 0 then
                    Test:Skip("this thread runs nothing now, so nothing shows whose thread it is")
                end

                Test:True(
                    Witness.StartsInGame(Stack),
                    `the thread runs a game script (its stack: {table.concat(Stack, ", ")})`
                )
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
