local Proof = require("@finalUNC/Support/Proof/Proof")
local Threads = require("@finalUNC/Support/Closures/Threads")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"oth.is_hooked">

local Definition: Types.Definition = {
    Name = "oth.is_hooked",
    Category = "Threads",
    Tier = "Optional",
    Aliases = { "oth.ishooked" },
    Lane = "Hooks",
    Purpose = "Tells whether a function has a hook from oth.hook",
    Signature = "oth.is_hooked(Target: (...any) -> ...any): boolean",
    Cases = Proof.BeforeEach(Threads.ProveOthHook, {
        {
            Name = "is false without a hook",
            Level = "Core",
            Expect = "exactly false for a C function that nobody hooked",
            Fix = "Look the Closure pointer up in the list that oth.hook writes, and push a boolean",
            Run = function(Test: Test)
                Test:False(Test.Target(Threads.OthTarget(Test)), "the result without a hook")
            end,
        },
        {
            Name = "is true with a hook",
            Level = "Core",
            Expect = "exactly true after oth.hook",
            Fix = "Add the target to the list in oth.hook, after the hook is active",
            Run = function(Test: Test)
                Test:True(Test.Target((Threads.HookedTarget(Test))), "the result with a hook")
            end,
        },
        {
            Name = "is false after the unhook",
            Level = "Core",
            Expect = "exactly false after oth.unhook",
            Fix = "Remove the entry of the target when its last hook is gone. An empty list of hooks must not count as hooked",
            Run = function(Test: Test)
                local Unhook = Test:Need("oth.unhook")
                local Target, Original = Threads.HookedTarget(Test)

                if not pcall(Unhook, Target, Original) or Target() ~= "Original" then
                    Test:Skip("this check also needs an oth.unhook that works")
                end

                Test:False(Test.Target(Target), "the result after oth.unhook")
            end,
        },
        {
            Name = "tells two functions apart",
            Level = "Strict",
            Expect = "false for a second C function while the first has a hook",
            Fix = "Use the Closure pointer as the key. Two newcclosure functions can have the same native entry function",
            Run = function(Test: Test)
                Threads.HookedTarget(Test)
                Test:False(Test.Target(Threads.OthTarget(Test)), "the result for the second function")
            end,
        },
    }),
}

return Definition
