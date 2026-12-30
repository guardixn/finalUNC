local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"isexecutorthread">

local Definition: Types.Definition = {
    Name = "isexecutorthread",
    Category = "Threads",
    Tier = "Optional",
    Aliases = { "is_executor_thread", "isourthread", "is_our_thread" },
    Purpose = "Tells if a thread belongs to the executor and not to a script of the game",
    Signature = "isexecutorthread(Thread: thread?): boolean",
    Cases = {
        {
            Name = "is true for the running thread",
            Level = "Core",
            Expect = "exactly true for the thread of this check",
            Fix = "Mark each thread that the executor starts, for example in the extra space of the lua_State, and return that mark as a boolean",
            Run = function(Test: Test)
                Test:True(Test.Target(coroutine.running()), "the result for the running thread")
            end,
        },
        {
            Name = "is true for threads that an executor script makes",
            Level = "Core",
            Expect = "exactly true for a thread from coroutine.create and for a thread from task.spawn",
            Fix = "Copy the mark from the parent to the new thread in the userthread callback of the VM. Do not compare with one saved main thread",
            Run = function(Test: Test)
                local Spawned: thread = task.spawn(function()
                    coroutine.yield()
                end)

                Test:Defer(function()
                    coroutine.close(Spawned)
                end)
                Test:True(Test.Target(coroutine.create(function(): () end)), "the result for a new coroutine")
                Test:True(Test.Target(Spawned), "the result for a thread from task.spawn")
            end,
        },
        {
            Name = "is false for a game script",
            Level = "Core",
            Expect = "exactly false for the thread of a script that belongs to the game",
            Fix = "Read the mark of the lua_State. The identity number is not enough, because core scripts also have a high identity",
            Run = function(Test: Test)
                local Check = Test.Target

                Test:False(
                    Witness.Run(Test, function(): boolean
                        return (Check(coroutine.running()))
                    end),
                    "the result for the thread of a game script"
                )
            end,
        },
        {
            Name = "looks at the thread in the argument",
            Level = "Core",
            Expect = "exactly true for the thread of this check, also when the call comes from the thread of a game script",
            Fix = "Read the mark of the thread in the argument with lua_tothread. The mark of L is the one of the thread that asks",
            Run = function(Test: Test)
                local Check, Mine: thread = Test.Target, coroutine.running()

                Test:True(
                    Witness.Run(Test, function(): boolean
                        return (Check(Mine))
                    end),
                    "the result for the thread of this check, asked on the thread of a game script"
                )
            end,
        },
        {
            Name = "a new thread belongs to its maker",
            Level = "Core",
            Expect = "for a coroutine with a function of your script, true if your script made the coroutine, and false if a script of the game made it",
            Fix = "Copy the mark from the parent thread in the callback L->global->cb.userthread. Do not look for functions of the game on the stack of the thread",
            Run = function(Test: Test)
                local Create = Witness.Game(Test).coroutine.create
                local Mine: thread = Create(coroutine.yield)
                local Other: thread = Create(coroutine.yield)

                Witness.Run(Test, function(): ()
                    Other = Create(coroutine.yield)
                end)
                Test:True(Test.Target(Mine), "the result for a coroutine of this script")
                Test:False(Test.Target(Other), "the result for a coroutine of a game script")
            end,
        },
        {
            Name = "uses the running thread by default",
            Level = "Strict",
            Expect = "exactly true without an argument",
            Fix = "If lua_isnoneornil is true for the first argument, use L",
            Run = function(Test: Test)
                if string.find(Test.TargetName, "our", 1, true) then
                    Test:Skip("the docs for isourthread do not give the argument a default")
                end

                Test:True(Test.Target(), "the result without an argument")
            end,
        },
        {
            Name = "is never true for another type",
            Level = "Strict",
            Expect = "a number and a table give an error or false",
            Fix = "Check the argument with luaL_checktype(L, 1, LUA_TTHREAD). Do not use the running thread when the type is wrong",
            Run = function(Test: Test)
                for _, v: any in { 1, {} } do
                    local Success: boolean, Result: unknown = pcall(Test.Target, v)

                    Test:False(Success and Result == true, `a {type(v)} gives true`)
                end
            end,
        },
    },
}

return Definition
