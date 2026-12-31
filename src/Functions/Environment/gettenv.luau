local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"gettenv">

local function MakeThread(Test: Test): (thread, ExecutorTypes.Table)
    local Own: ExecutorTypes.Table = setmetatable({}, {
        __index = getfenv(0),
    })

    local Thread: thread = coroutine.create(function()
        setfenv(0, Own)
        coroutine.yield()
    end)

    Test:Defer(function()
        coroutine.close(Thread)
    end)
    coroutine.resume(Thread)

    return Thread, Own
end

local Definition: Types.Definition = {
    Name = "gettenv",
    Category = "Environment",
    Tier = "Standard",
    Aliases = { "getstateenv" },
    Purpose = "Returns the global table of one thread",
    Signature = "gettenv(Thread: thread?): {[any]: any}?",
    Cases = {
        {
            Name = "gives the globals of the current thread",
            Level = "Core",
            Expect = "gettenv(coroutine.running()) is the table that getfenv(0) gives",
            Fix = "Push the gt field of the thread. This is the same as lua_getfenv on a thread value",
            Run = function(Test: Test)
                local Result = Test:Type(Test.Target(coroutine.running()), "table", "the globals of the current thread")

                Test:Equal(Result, getfenv(0), "the table, compared with getfenv(0)")
            end,
        },
        {
            Name = "gives the globals of another thread",
            Level = "Core",
            Expect = "a thread that changed its globals with setfenv(0, Table) gives that table, and the calling thread keeps its own",
            Fix = "Read gt from the thread in the first argument (lua_tothread(L, 1)->gt). If you use L->gt or getfenv of the caller, each thread gives the same table",
            Run = function(Test: Test)
                local Thread: thread, Own = MakeThread(Test)

                Test:Equal(
                    Test.Target(Thread),
                    Own,
                    "the globals of the other thread, compared with the table that it set"
                )
                Test:Differs(Test.Target(coroutine.running()), Own, "the globals of the current thread")
            end,
        },
        {
            Name = "gives the globals of a game thread",
            Level = "Core",
            Expect = "for a running thread of a game script, the result is the table that getfenv(0) of a game function gives in this thread",
            Fix = "Do not replace the result with an executor table for threads that the executor did not make. Return gt of each thread of this Luau state",
            Run = function(Test: Test)
                local Game, Results: ExecutorTypes.Table?, Want: unknown = Witness.Game(Test), nil, nil
                local Reader: thread = coroutine.create(function(Thread: thread)
                    Results = table.pack(pcall(Test.Target, Thread))
                end)

                Witness.Run(Test, function(): ()
                    Want = Game.getfenv(0)
                    coroutine.resume(Reader, coroutine.running())
                end)

                local Result = Test:Type(Results, "table", "the results of gettenv in a second thread")

                Test:True(Result[1], "gettenv returned without an error")
                Test:Equal(Result[2], Want, "the globals of the game thread, compared with its getfenv(0)")
            end,
        },
        {
            Name = "works on a thread that has not started",
            Level = "Core",
            Expect = "a new coroutine has the globals of the thread that made it",
            Fix = "Do not read the environment from the call stack, because a new thread has no call frame yet. lua_newthread already sets gt",
            Run = function(Test: Test)
                local Thread: thread = coroutine.create(function() end)

                Test:Equal(
                    Test.Target(Thread),
                    getfenv(0),
                    "the globals of the new thread, compared with those of its creator"
                )
            end,
        },
        {
            Name = "ignores the environment of the function",
            Level = "Strict",
            Expect = "setfenv on the function of a thread does not change the globals of the thread",
            Fix = "Return gt of the thread, not env of the closure that the thread runs. They are two different fields",
            Run = function(Test: Test)
                local Action: any = setfenv(function() end, {})

                Test:Equal(
                    Test.Target(coroutine.create(Action)),
                    getfenv(0),
                    "the globals of the new thread, compared with those of its creator"
                )
            end,
        },
        {
            Name = "gives the live table",
            Level = "Strict",
            Expect = "a value that is written to the result is in the globals of the thread",
            Fix = "Push the table itself. A copy with the same content loses each write",
            Run = function(Test: Test)
                local Thread: thread, Own = MakeThread(Test)
                local Key: string, Value: string = Values.RandomName(), Values.RandomName()
                local Result = Test:Type(Test.Target(Thread), "table", "the globals of the other thread")

                Result[Key] = Value
                Test:Equal(rawget(Own, Key), Value, "the value in the globals of the thread")
            end,
        },
        {
            Name = "uses the current thread without an argument",
            Level = "Strict",
            Expect = "a call without an argument gives the globals of the current thread. An error is also correct, because some executors need the argument",
            Fix = "If the first argument is missing, use L itself. If you want to require it, raise an argument error and do not return nil",
            Run = function(Test: Test)
                local Success: boolean, Result: unknown = pcall(function(): unknown
                    return Test.Target()
                end)

                if not Success then
                    Test:Note("this executor needs the argument")
                    return
                end

                Test:Equal(Result, getfenv(0), "the result without an argument, compared with getfenv(0)")
            end,
        },
        {
            Name = "gives no table from the Luau state of an Actor",
            Level = "Strict",
            Expect = "for a thread of an Actor the call returns nil or raises an error",
            Fix = "Compare Thread->global with L->global. If they differ, push nil. A table from another Luau state must not get into this one, because the two garbage collectors then damage each other",
            Run = function(Test: Test)
                local GetThreads = Test:Need("getactorthreads")
                local Success: boolean, Threads = pcall(GetThreads)

                if not Success or type(Threads) ~= "table" or type(Threads[1]) ~= "thread" then
                    Test:Skip("getactorthreads gives no thread in this game")
                end

                Test:GivesNone("a thread of an Actor", Test.Target, Threads[1])
            end,
        },
        {
            Name = "has a secret global of a game script",
            Level = "Core",
            Expect = "in the finalUNC lobby, the globals of the waiting thread of a game script have a random text that only this script and the server know",
            Fix = "Read gt from the thread in argument 1. For a thread of the game this is the global table of its script, and not the table of the executor",
            Run = function(Test: Test)
                local Vault = Lobby.NeedFixture(Test, "Scripts", "Vault", "a script with a secret global")
                local Thread: unknown = Test:Need("getscriptthread")(Vault)

                if type(Thread) ~= "thread" then
                    Test:Skip("getscriptthread gives no thread for the script Vault. See its own result")
                end

                local Globals = Test:Type(Test.Target(Thread :: thread), "table", "the globals of the thread")

                Judge.CheckAnswer(
                    Test,
                    "Environment",
                    Env.Read(Globals, "TestbedSecret"),
                    "the text of the global TestbedSecret"
                )
            end,
        },
    },
}

return Definition
