local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Threads = require("@finalUNC/Support/Closures/Threads")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"oth.unhook">

local Definition: Types.Definition = {
    Name = "oth.unhook",
    Category = "Threads",
    Tier = "Extended",
    Lane = "Hooks",
    Purpose = "Removes a hook that oth.hook made",
    Signature = "oth.unhook(Target: (...any) -> ...any, HookOrOriginal: ((...any) -> ...any)?): boolean",
    Cases = Proof.BeforeEach(Threads.ProveOthHook, {
        {
            Name = "the VM runs the original again",
            Level = "Core",
            Expect = "Text:reverse() gives the reversed text again after a hook on string.reverse and oth.unhook",
            Fix = "Write the saved c.f and c.cont back into the Closure object. For Text:reverse(), the VM reads the function from the metatable of strings, so a new function in a table does not reach this call",
            Run = function(Test: Test)
                local Trap = Hooks.NewTrap()
                local Original = Threads.OthHook(Test, Hooks.Method, Trap.Hook)

                Trap.SetOriginal(Original)

                local During = Trap.Read()

                Test:Runs("oth.unhook for string.reverse", Test.Target, Hooks.Method, Original)
                Test:Equal(During, Trap.Answer, "the result of Text:reverse() with the hook")
                Test:Equal(Trap.Read(), Trap.Plain, "the result of Text:reverse() after oth.unhook")
            end,
        },
        {
            Name = "restores the function",
            Level = "Core",
            Expect = "after oth.unhook, the target gives its own results again",
            Fix = "Write the saved c.f and c.cont back into the closure of the target when its last hook is removed",
            Run = function(Test: Test)
                local Target, Original = Threads.HookedTarget(Test)

                Test:Runs("oth.unhook", Test.Target, Target, Original)
                Test:Same(table.pack(Target(1, 2)), table.pack("Original", 1, 2), "the results after oth.unhook")
            end,
        },
        {
            Name = "reports success",
            Level = "Strict",
            Expect = "the result is true, or nothing in executors that do not document a result",
            Fix = "Return true when you removed a hook. false means that nothing changed",
            Run = function(Test: Test)
                local Target, Original = Threads.HookedTarget(Test)
                local Result = Test:Runs("oth.unhook", Test.Target, Target, Original)

                Test:True(Result == nil or Result, "whether the return value is true or nothing")
            end,
        },
        {
            Name = "does not report success without a hook",
            Level = "Strict",
            Expect = "a function that was never hooked gives false, nil or an error, and still works",
            Fix = "Look the target up in your hook list. If it is not there, return false and do not write to the closure",
            Run = function(Test: Test)
                local Target = Threads.OthTarget(Test)
                local Success: boolean, Result: unknown = pcall(Test.Target, Target, Target)

                Test:False(Success and Result == true, "oth.unhook of a function without a hook gives true")
                Test:Same(table.pack(Target(1, 2)), table.pack("Original", 1, 2), "the results of the function")
            end,
        },
        {
            Name = "keeps the returned original usable",
            Level = "Strict",
            Expect = "the function that oth.hook returned still runs the original after oth.unhook",
            Fix = "Do not clear or free the copy of the original when you remove the hook. A script can still hold it",
            Run = function(Test: Test)
                local Target, Original = Threads.HookedTarget(Test)

                Test:Runs("oth.unhook", Test.Target, Target, Original)
                Test:Same(
                    table.pack(Test:Runs("the returned function after oth.unhook", Original, 3, 4)),
                    table.pack("Original", 3, 4),
                    "the results of the returned function"
                )
            end,
        },
        {
            Name = "allows a new hook",
            Level = "Strict",
            Expect = "the target can be hooked again after oth.unhook, and only the new hook runs",
            Fix = "Remove the whole entry of the target from your hook list. An old entry makes the next oth.hook save the wrong original",
            Run = function(Test: Test)
                local Target, Original = Threads.HookedTarget(Test)

                Test:Runs("oth.unhook", Test.Target, Target, Original)
                Original = Threads.OthHook(Test, Target, function(...: any): ...any
                    return "New", Original(...)
                end)
                Test:Same(
                    table.pack(Target(1, 2)),
                    table.pack("New", "Original", 1, 2),
                    "the results with the new hook"
                )
            end,
        },
    }),
}

return Definition
