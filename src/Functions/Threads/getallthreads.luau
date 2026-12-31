local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Threads = require("@finalUNC/Support/Closures/Threads")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"getallthreads">

local function CheckCaller(Test: Test): thread
    local Get, Thread: thread, List: unknown = Test.Target, coroutine.running(), nil

    Witness.Run(Test, function(): ()
        Thread, List = coroutine.running(), Get()
    end)
    Test:Contains(List, Thread, "the list of threads for a call on the thread of a game script")

    return Thread
end

local function HasWaitingThread(Test: Test, Known: thread): boolean
    local Game = Witness.Game(Test)

    for _, v: thread in next, Test.Target() do
        if v ~= Known and Witness.StartsInGame(Witness.Stack(Game, v)) then
            return true
        end
    end

    return false
end

local Definition: Types.Definition = {
    Name = "getallthreads",
    Category = "Threads",
    Tier = "Extra",
    Aliases = { "get_all_threads" },
    Purpose = "Returns every Luau thread that is alive in the current Lua state",
    Signature = "getallthreads(): {thread}",
    Timeout = 20,
    Cases = {
        {
            Name = "returns only threads",
            Level = "Core",
            Expect = "a table that is not empty, and each value in it is a thread",
            Fix = "Walk the heap with luaM_visitgco and keep only objects with the type LUA_TTHREAD",
            Run = function(Test: Test)
                local List = Test:Type(Test.Target(), "table", "the return value")
                local Count: number = 0

                for _, v: unknown in next, List do
                    Count += 1
                    Test:Type(v, "thread", `entry {Count} of the list`)
                end

                Test:True(Count > 0, "the list has an entry")
            end,
        },
        {
            Name = "contains the running thread",
            Level = "Core",
            Expect = "the thread that calls the function is in the list",
            Fix = "Do not skip the thread of the caller (L). It is a heap object like the others",
            Run = function(Test: Test)
                Test:Contains(Test.Target(), coroutine.running(), "the list of threads")
            end,
        },
        {
            Name = "contains a suspended coroutine",
            Level = "Core",
            Expect = "a coroutine that waits in coroutine.yield is in the list, also when the coroutine.create of a game script made it",
            Fix = "The scheduler of the engine does not know threads from coroutine.create. Walk the garbage collector pages and not a scheduler list, and not a list of the threads that your own functions made",
            Run = function(Test: Test)
                local Library = Witness.Game(Test).coroutine
                local Thread: thread = Library.create(Library.yield)

                Library.resume(Thread)
                Test:Defer(function()
                    Library.close(Thread)
                end)
                Test:Contains(Test.Target(), Thread, "the list of threads")
            end,
        },
        {
            Name = "contains a coroutine that never ran",
            Level = "Strict",
            Expect = "a coroutine that was created but not started is in the list",
            Fix = "Do not filter by status or by an empty call stack. Skip only objects that isdead reports",
            Run = function(Test: Test)
                local Thread: thread = coroutine.create(function(): () end)

                Test:Contains(Test.Target(), Thread, "the list of threads")
                Test:Equal(coroutine.status(Thread), "suspended", "the status of the coroutine")
            end,
        },
        {
            Name = "contains threads of the game",
            Level = "Core",
            Expect = "the list has the thread that calls the function for a game script, and a thread that waits in the code of a game script. In the finalUNC lobby, this is the thread of the script Signals, which waits for an event since the player joined",
            Fix = "Walk the garbage collector pages of the Luau state of the game. Do not return only the threads that the executor started",
            Run = function(Test: Test)
                local Caller: thread, Script = CheckCaller(Test), Lobby.Find("Scripts", "Signals")

                if Script then
                    local Thread: thread? = Threads.FindScript(Test, Test.Target(), Script)

                    Test:True(Thread ~= nil, "whether the list has the thread of the lobby script Signals")
                    return
                end

                if not HasWaitingThread(Test, Caller) then
                    Test:Unproven(
                        "no thread in the list waits in the code of a game script, and this game may have none"
                    )
                end
            end,
        },
        {
            Name = "leaves out other Luau states",
            Level = "Strict",
            Expect = "no thread in the list runs the script of an Actor of the lobby, because each Actor has its own state",
            Fix = "Walk only the pages of L->global. A value from another global_State crashes the client when a script uses it",
            Run = function(Test: Test)
                local Worker = Lobby.Find("Scripts", "Actors.Parallel.Worker")
                    or Test:Skip("this game has no Actor whose script finalUNC knows, as in the finalUNC lobby")
                local Thread: thread? = Threads.FindScript(Test, Test.Target(), Worker)

                Test:Equal(Thread, nil, "the thread in the list that runs the script of an Actor")
            end,
        },
        {
            Name = "has no limit",
            Level = "Strict",
            Expect = "500 suspended coroutines are all in the list",
            Fix = "Use a list that grows, not a buffer of fixed size. Collect the pointers first and push them later, because a push can start the garbage collector during the walk",
            Run = function(Test: Test)
                local Added: { thread }, Found: { [thread]: boolean } = {}, {}

                for _ = 1, 500 do
                    table.insert(Added, Threads.NewThread(Test))
                end

                for _, v: thread in next, Test:Type(Test.Target(), "table", "the return value") do
                    Found[v] = true
                end

                local Count: number = 0

                for _, v: thread in Added do
                    Count += Found[v] and 1 or 0
                end

                Test:Equal(Count, 500, "the number of new coroutines in the list")
            end,
        },
        {
            Name = "returns a new table",
            Level = "Strict",
            Expect = "a change to one result does not change the next result",
            Fix = "Make a new table for each call. Do not return a table that the executor uses itself",
            Run = function(Test: Test)
                local First = Test:Type(Test.Target(), "table", "the return value")

                table.clear(First)
                Test:Contains(Test.Target(), coroutine.running(), "the list from the second call")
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
