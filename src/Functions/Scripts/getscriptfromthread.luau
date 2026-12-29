local LiveScripts = require("@finalUNC/Support/LiveScripts")
local Scripts = require("@finalUNC/Support/Scripts")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Witness")

type Test = Types.TestOf<"getscriptfromthread">

local Definition: Types.Definition = {
    Name = "getscriptfromthread",
    Category = "Scripts",
    Tier = "Standard",
    Timeout = 20,
    Purpose = "Returns the script that a thread belongs to",
    Signature = "getscriptfromthread(Thread: thread): (BaseScript | ModuleScript)?",
    Cases = {
        {
            Name = "finds the script of a waiting thread",
            Level = "Core",
            Expect = "the thread of a LocalScript that waits gives that LocalScript",
            Fix = "Take the thread from argument 1 with lua_tothread. Do not use the thread that calls the function",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)
                local Thread = LiveScripts.NeedThread(Test, Fixture, Fixture.Script)
                local Result = Test:Runs("getscriptfromthread", Test.Target, Thread)

                Test:Equal(Result, Fixture.Script, "the script of the thread")
            end,
        },
        {
            Name = "finds the script of a running game thread",
            Level = "Core",
            Expect = "in a function that a game script calls, coroutine.running() gives this game script",
            Fix = "Lock the weak script reference in the data behind lua_State.userdata and push the instance. Threads for connections and render steps have this reference too",
            Run = function(Test: Test)
                local Result = Witness.Run(Test, function(): any
                    return Test.Target(coroutine.running())
                end)

                Test:Type(Result, "Instance", "the script of the game thread")
                Test:True(Scripts.Owns(Result), "the result is the game script that called")
            end,
        },
        {
            Name = "an executor thread has no script",
            Level = "Core",
            Expect = "the thread of this check gives nil",
            Fix = "Threads of the executor must have no script reference. If your executor uses a hidden LocalScript, return nil for its threads",
            Run = function(Test: Test)
                local Result = Test:Runs("getscriptfromthread", Test.Target, coroutine.running())

                Test:Equal(Result, nil, "the script of the executor thread")
                Scripts.NeedGameCall(Test)
            end,
        },
        {
            Name = "new executor threads have no script",
            Level = "Strict",
            Expect = "a coroutine that did not start and a task.spawn thread that waits both give nil",
            Fix = "A new thread copies the script reference of its parent. Make sure that the parent thread of the executor has none",
            Run = function(Test: Test)
                local Fresh: thread = coroutine.create(function() end)
                local Waiting: thread = task.spawn(function()
                    coroutine.yield()
                end)

                Test:Defer(function()
                    task.cancel(Waiting)
                end)
                Test:Equal(Test:Runs("getscriptfromthread", Test.Target, Fresh), nil, "the script of a new coroutine")

                local Result = Test:Runs("getscriptfromthread", Test.Target, Waiting)

                Test:Equal(Result, nil, "the script of a waiting thread")
                Scripts.NeedGameCall(Test)
            end,
        },
        {
            Name = "ignores a false script global",
            Level = "Strict",
            Expect = "an executor thread whose global script is a LocalScript still gives nil",
            Fix = "Do not read script from lua_State.gt or from the environment of the running function. Any code can write that global",
            Run = function(Test: Test)
                local Results = LiveScripts.RunAs(Test, function(): any
                    return Test.Target(coroutine.running())
                end)

                Test:True(Results ~= nil and Results[1], "getscriptfromthread returned without an error")
                Test:Equal(Results[2], nil, "the script of the executor thread")
                Scripts.NeedGameCall(Test)
            end,
        },
        {
            Name = "ignores changes of the script global",
            Level = "Strict",
            Expect = "the result stays the same after the script global is nil and after it is another script",
            Fix = "Use the script reference that the engine stores for each thread, not the global with the name script",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)
                local Thread = LiveScripts.NeedThread(Test, Fixture, Fixture.Script)

                local function Call(): any
                    return Test.Target(Thread)
                end

                local Result = LiveScripts.WithScript(Test, Fixture, nil, Call)

                Test:Equal(Result, Fixture.Script, "the script while the global is nil")

                local Value = LiveScripts.WithScript(Test, Fixture, Test:Make("LocalScript"), Call)

                Test:Equal(Value, Fixture.Script, "the script while the global is another script")
            end,
        },
        {
            Name = "keeps two scripts apart",
            Level = "Strict",
            Expect = "the threads of two running scripts give their own scripts",
            Fix = "Read the reference of the given thread each time. Do not cache the first result for the global state",
            Run = function(Test: Test)
                local Fixture = LiveScripts.New(Test)
                local Second = Fixture.Second()
                local A = LiveScripts.NeedThread(Test, Fixture, Fixture.Script)
                local B = LiveScripts.NeedThread(Test, Fixture, Second)
                local Result = Test:Runs("getscriptfromthread", Test.Target, A)

                Test:Equal(Result, Fixture.Script, "the script of the first thread")
                Test:Equal(Test:Runs("getscriptfromthread", Test.Target, B), Second, "the script of the second thread")
            end,
        },
        {
            Name = "rejects values that are not threads",
            Level = "Strict",
            Expect = "a number and a string raise an error",
            Fix = "Check argument 1 with luaL_checktype(L, 1, LUA_TTHREAD). lua_tothread gives a null pointer for other types",
            Run = function(Test: Test)
                Test:Rejects("getscriptfromthread(5)", Test.Target, 5)
                Test:Rejects('getscriptfromthread("text")', Test.Target, "text")
                Scripts.NeedModule(Test)
            end,
        },
    },
}

return Definition
