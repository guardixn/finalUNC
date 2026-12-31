local Closures = require("@finalUNC/Support/Closures/Closures")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"checkcaller">

local Definition: Types.Definition = {
    Name = "checkcaller",
    Category = "Closures",
    Tier = "Standard",
    Lane = "Hooks",
    Purpose = "Tells whether the current code runs on an executor thread, so a hook can separate your calls from game calls",
    Signature = "checkcaller(): boolean",
    Cases = {
        {
            Name = "true in your own script",
            Level = "Core",
            Expect = "true for a direct call and for a call inside pcall",
            Fix = "Mark the thread of each script when you start it, and read the mark from the lua_State of the call. Push a boolean",
            Run = function(Test: Test)
                local Success: boolean, Result: unknown = pcall(Test.Target)

                Test:True(Test.Target(), "the result of a direct call")
                Test:True(Success, "whether checkcaller works inside pcall")
                Test:True(Result, "the result inside pcall")
            end,
        },
        {
            Name = "true after a wait",
            Level = "Core",
            Expect = "true after task.wait, when the scheduler of the game resumed the thread",
            Fix = "Store the mark on the thread. A global flag that you set while a script starts is wrong after the first yield",
            Run = function(Test: Test)
                task.wait()
                Test:True(Test.Target(), "the result after task.wait")
            end,
        },
        {
            Name = "true in task.spawn",
            Level = "Core",
            Expect = "true in a new thread that your script starts with task.spawn",
            Fix = "Copy the mark to child threads. The callback L->global->cb.userthread runs for each new thread and gives you its parent",
            Run = function(Test: Test)
                local Success: boolean, Result: unknown = false, nil

                task.spawn(function()
                    Success, Result = pcall(Test.Target)
                end)
                Test:True(Success and Result, "the result in the new thread")
            end,
        },
        {
            Name = "true in a hook when you call",
            Level = "Core",
            Expect = "a hook sees true when your own script calls the hooked function",
            Fix = "Ask about the lua_State that runs the hook. If your C handler runs the hook on another thread, that thread needs the mark of the caller",
            Run = function(Test: Test)
                for _, v in { Closures.Luau, Closures.Native } do
                    local Target, Check = v.Make(Test, Closures.Echo("old")), Test.Target

                    Hooks.Replace(Test, Target, function(): ...any
                        return "new", Check()
                    end)

                    local First, Result = Test:Runs(`a call of {v.Name} with checkcaller in the hook`, Target)

                    if First ~= "new" then
                        Test:Skip("this check also needs a hookfunction that works")
                    end

                    Test:True(Result, `the result in the hook of {v.Name}`)
                end
            end,
        },
        {
            Name = "false when the game calls",
            Level = "Core",
            Expect = "a function of your script sees false when a script of the game calls it, as in a hook",
            Fix = "Decide by the thread and not by the running function. A hook is always executor code, so its proto or its environment tells you nothing about the caller",
            Run = function(Test: Test)
                local Check = Test.Target

                Test:False(
                    Witness.Run(Test, function(): boolean
                        return (Check())
                    end),
                    "the result on the thread of a game script"
                )
            end,
        },
        {
            Name = "a new thread belongs to its maker",
            Level = "Core",
            Expect = "in a coroutine that only runs a function of your script, true if your script made the coroutine, and false if a script of the game made it",
            Fix = "Copy the mark from the parent thread in the callback L->global->cb.userthread. Do not look for functions of the game on the stack or in the globals of the thread",
            Run = function(Test: Test)
                local Game, Globals, Check = Witness.Game(Test), getfenv(0), Test.Target

                Test:True(Closures.AskInCoroutine(Game, Globals, Check), "the result in a coroutine of this script")
                Test:False(
                    Witness.Run(Test, function(): unknown
                        return Closures.AskInCoroutine(Game, Globals, Check)
                    end),
                    "the result in a coroutine of a game script"
                )
            end,
        },
        {
            Name = "true in other new threads",
            Level = "Strict",
            Expect = "true in coroutine.create, coroutine.wrap, task.defer and task.delay",
            Fix = "Copy the mark in the userthread callback of the VM, because it runs for all these functions. A hook on task.spawn alone misses the others",
            Run = function(Test: Test)
                local Results: { [string]: unknown } = {}

                local function Write(Name: string): ()
                    local Success: boolean, Result: unknown = pcall(Test.Target)

                    Results[Name] = Success and Result
                end

                coroutine.resume(coroutine.create(Write), "coroutine.create")
                coroutine.wrap(Write)("coroutine.wrap")
                task.defer(Write, "task.defer")
                task.delay(0, Write, "task.delay")
                Test:Until(function(): boolean
                    return Results["task.defer"] ~= nil and Results["task.delay"] ~= nil
                end)

                for _, v: string in { "coroutine.create", "coroutine.wrap", "task.defer", "task.delay" } do
                    Test:True(Results[v], `the result in a thread from {v}`)
                end
            end,
        },
        {
            Name = "true in a signal callback",
            Level = "Core",
            Expect = "true in a function that your script connected to RunService.Heartbeat, which the engine calls",
            Fix = "The engine runs the callback on another thread than the one that called Connect. Copy the mark from the parent thread in the userthread callback of the VM. Do not look for the thread that resumed the callback, because there is none",
            Run = function(Test: Test)
                local HasRun: boolean, Success: boolean, Result: unknown = false, false, nil

                Test:Connect(game:GetService("RunService").Heartbeat, function(): ()
                    Success, Result = pcall(Test.Target)
                    HasRun = true
                end)

                if not Test:Until(function(): boolean
                    return HasRun
                end) then
                    Test:Skip("RunService.Heartbeat did not call its function in 3 seconds")
                end

                Test:True(Success and Result, "the result in the callback")
            end,
        },
        {
            Name = "stays true in many threads",
            Level = "Strict",
            Expect = "20 threads that wait at the same time get true each of five times",
            Fix = "Do not keep only the last started thread. Each thread needs its own mark, for example in its thread userdata",
            Run = function(Test: Test)
                local Finished: number, Wrong: number = 0, 0

                for _ = 1, 20 do
                    task.spawn(function()
                        for _ = 1, 5 do
                            task.wait()

                            local Success: boolean, Result: unknown = pcall(Test.Target)

                            Wrong += Success and Result == true and 0 or 1
                        end

                        Finished += 1
                    end)
                end

                Test:Until(function(): boolean
                    return Finished == 20
                end, 8)
                Test:Equal(Finished, 20, "the number of threads that finished")
                Test:Equal(Wrong, 0, "the number of wrong results")
            end,
        },
        {
            Name = "keeps the thread identity",
            Level = "Strict",
            Expect = "getthreadidentity gives the same number before and after the call",
            Fix = "Only read the thread data. Do not change the identity to find out who calls",
            Run = function(Test: Test)
                local GetIdentity = Test:Need("getthreadidentity")
                local Before = GetIdentity()

                Test.Target()
                Test:Equal(GetIdentity(), Before, "the identity after checkcaller")
            end,
        },
        {
            Name = "true again after the game called your function",
            Level = "Strict",
            Expect = "false while a game script runs your function, and true in your own thread directly after that",
            Fix = "Ask about the thread of each call. One flag for all threads keeps the answer of the last call, and then your own calls look like calls of the game",
            Run = function(Test: Test)
                for Turn: number = 1, 3 do
                    local Inside: unknown = nil

                    Witness.Run(Test, function(): ()
                        Inside = Test.Target()
                    end)

                    Test:Equal(Inside, false, `the result inside call {Turn} of the game`)
                    Test:Equal(Test.Target(), true, `the result in your own thread after call {Turn}`)
                end
            end,
        },
    },
}

return Definition
