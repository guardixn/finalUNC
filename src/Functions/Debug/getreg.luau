local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Threads = require("@finalUNC/Support/Closures/Threads")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"getreg">

local function Wait(Test: Test, Tasks: typeof(task)): thread
    local Thread: thread = Tasks.spawn(function(): ()
        Tasks.wait(60)
    end)

    Test:Defer(function(): ()
        Tasks.cancel(Thread)
    end)

    return Thread
end

local function Holds(Test: Test, Thread: thread): boolean
    return Test:Until(function(): boolean
        return Values.Has(Test:Type(Test.Target(), "table", "the return value"), Thread)
    end)
end

local Definition: Types.Definition = {
    Name = "getreg",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "debug.getregistry", "getregistry", "debug.getreg" },
    Purpose = "Returns the registry table of the Luau VM",
    Signature = "getreg(): {[any]: any}",
    Cases = {
        {
            Name = "registry holds a waiting thread",
            Level = "Core",
            Expect = "the result is a table, and a thread that waits in task.wait is a value in it",
            Fix = "Push the value at LUA_REGISTRYINDEX, or a copy of it. Roblox keeps each waiting thread there with lua_ref, so an empty table is wrong",
            Run = function(Test: Test)
                Test:True(Holds(Test, Wait(Test, task)), "the waiting thread is a value in the registry")
            end,
        },
        {
            Name = "registry holds a thread that the game started",
            Level = "Core",
            Expect = "a thread that waits after task.spawn and task.wait of a game script is a value in it too. In the finalUNC lobby, so is the thread of the script Waiting, which runs since the player joined",
            Fix = "Return the registry of the VM. A list of the threads that your own task library started does not have the threads of the game",
            Run = function(Test: Test)
                local Waiting = Lobby.Find("Scripts", "Waiting")

                Test:True(
                    Holds(Test, Wait(Test, Witness.Game(Test).task)),
                    "the thread that the task library of the game started is a value in the registry"
                )

                if Waiting then
                    Test:True(
                        Test:Until(function(): boolean
                            return Threads.FindScript(Test, Test.Target(), Waiting) ~= nil
                        end),
                        "the thread of the lobby script Waiting is a value in the registry"
                    )
                end
            end,
        },
        {
            Name = "each call shows the current content",
            Level = "Strict",
            Expect = "a thread that starts after the first call is in the result of a later call",
            Fix = "Return the registry itself. If you return a copy to protect the engine, make a new copy for each call and never save one",
            Run = function(Test: Test)
                local First = Test:Type(Test.Target(), "table", "the return value")
                local Thread: thread = Wait(Test, task)

                Test:True(Holds(Test, Thread), "a later result holds the thread that started after the first call")

                if not Values.Has(First, Thread) then
                    Test:Note("this executor returns a copy, so only a new call shows new threads")
                end
            end,
        },
        {
            Name = "registry is not a table of globals",
            Level = "Strict",
            Expect = "the result is not getgenv() and not shared",
            Fix = "LUA_REGISTRYINDEX and LUA_GLOBALSINDEX are two different pseudo indexes. Use the first one",
            Run = function(Test: Test)
                local Registry, Globals = Test:Type(Test.Target(), "table", "the return value"), Test:Find("getgenv")

                Test:False(rawequal(Registry, shared), "the registry is the shared table")

                if Globals then
                    Test:False(rawequal(Registry, Globals()), "the registry is the table of getgenv")
                end
            end,
        },
        {
            Name = "has the waiting thread of a game script",
            Level = "Strict",
            Expect = "one of the threads is the main thread of a script of the finalUNC lobby, with a random text in a local variable",
            Fix = "Give back the threads of the whole VM. The threads of the game are in the same registry as yours",
            Run = function(Test: Test)
                Judge.CheckThread(Test, Test.Target)
            end,
        },
    },
}

return Definition
