local Proof = require("@finalUNC/Support/Proof/Proof")
local Threads = require("@finalUNC/Support/Closures/Threads")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"oth.is_hook_thread">

local function AskInHook(Test: Test): unknown
    return Threads.ReadInHook(Test, function(): boolean
        return Test.Target()
    end)
end

local Definition: Types.Definition = {
    Name = "oth.is_hook_thread",
    Category = "Threads",
    Tier = "Extended",
    Aliases = { "oth.ishookthread" },
    Lane = "Hooks",
    Purpose = "Tells if the current thread runs a hook from oth.hook",
    Signature = "oth.is_hook_thread(): boolean",
    Cases = Proof.BeforeEach(Threads.ProveOthHook, {
        {
            Name = "is false outside a hook",
            Level = "Core",
            Expect = "exactly false on a normal thread",
            Fix = "Push a boolean with lua_pushboolean. Return false if the current lua_State is not in your list of hook threads",
            Run = function(Test: Test)
                Test:False(Test.Target(), "the result on a normal thread")
            end,
        },
        {
            Name = "is true in the hook",
            Level = "Core",
            Expect = "exactly true while the hook runs",
            Fix = "Mark the new thread before you start the hook on it, and read the mark of the current lua_State",
            Run = function(Test: Test)
                Test:True(AskInHook(Test), "the result in the hook")
            end,
        },
        {
            Name = "is false after the call",
            Level = "Core",
            Expect = "exactly false on the calling thread when the hooked call is done",
            Fix = "Keep the mark on the hook thread. A global flag, or a mark on the calling thread, stays set too long",
            Run = function(Test: Test)
                Test:True(AskInHook(Test), "the result in the hook")
                Test:False(Test.Target(), "the result after the call")
            end,
        },
        {
            Name = "is false on another thread during the hook",
            Level = "Strict",
            Expect = "exactly false on a coroutine from before the hook that runs while the hook runs",
            Fix = "Read the state of the current lua_State (L). A global flag or a counter of active hooks is true for every thread while one hook runs",
            Run = function(Test: Test)
                local Other: unknown = nil
                local Thread: thread = coroutine.create(function(): ()
                    Other = Test.Target()
                end)

                Test:True(
                    Threads.ReadInHook(Test, function(): boolean
                        coroutine.resume(Thread)

                        return Test.Target()
                    end),
                    "the result in the hook"
                )
                Test:False(Other, "the result on the other thread")
            end,
        },
        {
            Name = "is false after an error in the hook",
            Level = "Strict",
            Expect = "exactly false on the calling thread and on a new thread when the hook stopped with an error",
            Fix = "An error skips the code that clears a flag. Keep the state for each lua_State, or clear it also on the error path",
            Run = function(Test: Test)
                local Target = Threads.OthTarget(Test)
                local Success: boolean, Fresh: unknown = false, nil

                Threads.OthHook(Test, Target, function(): ()
                    error("the lantern is out")
                end)
                pcall(Target)
                Test:False(Test.Target(), "the result on the calling thread")
                task.spawn(function()
                    Success, Fresh = pcall(Test.Target)
                end)
                Test:True(Success, "whether the call on a new thread works")
                Test:False(Fresh, "the result on a new thread")
            end,
        },
    }),
}

return Definition
