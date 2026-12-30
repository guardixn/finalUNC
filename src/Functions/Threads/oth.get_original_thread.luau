local Proof = require("@finalUNC/Support/Proof/Proof")
local Threads = require("@finalUNC/Support/Closures/Threads")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"oth.get_original_thread">

local Definition: Types.Definition = {
    Name = "oth.get_original_thread",
    Category = "Threads",
    Tier = "Extended",
    Aliases = { "oth.getoriginalthread" },
    Lane = "Hooks",
    Purpose = "Inside a hook from oth.hook, returns the thread that called the hooked function",
    Signature = "oth.get_original_thread(): thread?",
    Cases = Proof.BeforeEach(Threads.ProveOthHook, {
        {
            Name = "returns the calling thread",
            Level = "Core",
            Expect = "in the hook, the result is the thread of the check that called the target",
            Fix = "Save the lua_State that called the C function when your entry function starts, and push that thread. The current thread is the hook thread",
            Run = function(Test: Test)
                local Seen = Threads.ReadInHook(Test, function(): thread?
                    return Test.Target()
                end)

                Test:Type(Seen, "thread", "the return value in the hook")
                Test:Equal(Seen, coroutine.running(), "the return value in the hook")
            end,
        },
        {
            Name = "follows each caller",
            Level = "Core",
            Expect = "two threads that call the target each see themselves",
            Fix = "Save the caller for each call. Do not return the main thread of the script or the thread that installed the hook",
            Run = function(Test: Test)
                local Target = Threads.OthTarget(Test)
                local Seen: thread? = nil

                Threads.OthHook(Test, Target, function(): ()
                    Seen = Test.Target()
                end)

                for Turn = 1, 2 do
                    local Caller: thread?, HasReturned: boolean = nil, false

                    Seen = nil
                    task.spawn(function()
                        Caller = coroutine.running()
                        pcall(Target)
                        HasReturned = true
                    end)
                    Test:True(
                        Test:Until(function(): boolean
                            return HasReturned
                        end),
                        `the call on new thread {Turn} returns`
                    )
                    Test:Equal(Seen, Caller, `the return value for new thread {Turn}`)
                end
            end,
        },
        {
            Name = "keeps the caller during another hooked call",
            Level = "Strict",
            Expect = "a hook that calls a second hooked function still gets its own caller after that call",
            Fix = "Save the caller with each hook thread. One global variable has the wrong thread, or nil, after a hooked call inside a hook",
            Run = function(Test: Test)
                local First, Second = Threads.OthTarget(Test), Threads.OthTarget(Test)
                local Seen: thread? = nil

                Threads.OthHook(Test, Second, function(): string
                    return "Second"
                end)
                Threads.OthHook(Test, First, function(): unknown
                    local Result = Second()

                    Seen = Test.Target()

                    return Result
                end)
                Test:Equal(First(), "Second", "the result of the hook that calls the second function")
                Test:Equal(Seen, coroutine.running(), "the return value in the first hook after the second call")
            end,
        },
        {
            Name = "finds a thread of the game",
            Level = "Strict",
            Expect = "when a script of the game calls the target, the result is the thread of that script",
            Fix = "Save the lua_State of each call. A saved thread of the executor is wrong for calls of the game, and scripts use this thread to find the script that called",
            Run = function(Test: Test)
                local Target = Threads.OthTarget(Test)
                local Seen: thread?, Caller: thread? = nil, nil

                Threads.OthHook(Test, Target, function(): ()
                    Seen = Test.Target()
                end)
                Witness.Run(Test, function(): ()
                    Caller = coroutine.running()
                    Target()
                end)
                Test:Type(Seen, "thread", "the return value in the hook")
                Test:Equal(Seen, Caller, "the return value for a call of a game script")
            end,
        },
        {
            Name = "is nil outside a hook",
            Level = "Strict",
            Expect = "nil before a hooked call and after it",
            Fix = "Return nil if the current lua_State is not a hook thread. Do not keep the last caller in a global variable",
            Run = function(Test: Test)
                Test:Equal(Test.Target(), nil, "the return value before the hook")
                Threads.HookedTarget(Test)
                Test:Equal(Test.Target(), nil, "the return value after a hooked call")
            end,
        },
        {
            Name = "is nil after an error in the hook",
            Level = "Strict",
            Expect = "nil on the calling thread when the hook stopped with an error",
            Fix = "Remove the saved caller also on the error path, or keep it with the hook thread",
            Run = function(Test: Test)
                local Target = Threads.OthTarget(Test)
                local Seen: thread? = nil

                Threads.OthHook(Test, Target, function(): ()
                    Seen = Test.Target()
                    error("the lantern is out")
                end)
                pcall(Target)
                Test:Type(Seen, "thread", "the return value in the hook")
                Test:Equal(Test.Target(), nil, "the return value after the error")
            end,
        },
    }),
}

return Definition
