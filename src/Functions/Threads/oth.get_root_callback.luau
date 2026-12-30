local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Threads = require("@finalUNC/Support/Closures/Threads")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"oth.get_root_callback">

local function RootOf(Test: Test, Target: ExecutorTypes.Function): ExecutorTypes.Function
    return Test:Type(Test.Target(Target), "function", "the return value in the hook")
end

local Definition: Types.Definition = {
    Name = "oth.get_root_callback",
    Category = "Threads",
    Tier = "Extended",
    Aliases = { "oth.getrootcallback" },
    Lane = "Hooks",
    Purpose = "Inside a hook from oth.hook, returns a function that runs the unhooked original",
    Signature = "oth.get_root_callback(): ((...any) -> ...any)?",
    Cases = Proof.BeforeEach(Threads.ProveOthHook, {
        {
            Name = "returns the original in the hook",
            Level = "Core",
            Expect = "the function runs the unhooked function with the arguments that it gets",
            Fix = "Save a copy of the C closure before the first hook, and return that copy. The patched closure would run the hook again",
            Run = function(Test: Test)
                local Results = Threads.ReadInHook(Test, function(Target: ExecutorTypes.Function): { [any]: any }
                    return table.pack(RootOf(Test, Target)(5, 6))
                end)

                Test:Same(Results, table.pack("Original", 5, 6), "the results of the root function in the hook")
            end,
        },
        {
            Name = "skips every hook",
            Level = "Strict",
            Expect = "with two hooks, the root function of the newer hook does not run the older hook",
            Fix = "Keep the first original apart from the hook list. The next older hook is the result of oth.hook, not the root",
            Run = function(Test: Test)
                local Target = Threads.OthTarget(Test)

                Threads.OthHook(Test, Target, function(): string
                    return "First hook"
                end)
                Threads.OthHook(Test, Target, function(...: any): ...any
                    return RootOf(Test, Target)(...)
                end)
                Test:Equal(Target(1, 2), "Original", "the result of the root function with two hooks")
            end,
        },
        {
            Name = "is nil outside a hook",
            Level = "Strict",
            Expect = "nil before a hooked call and after it",
            Fix = "Return nil if the current lua_State is not a hook thread. Do not keep the last target in a global variable",
            Run = function(Test: Test)
                if not Test:Try(Test.Target) then
                    Test:Skip("this executor needs the hooked function as an argument, inside and outside of a hook")
                end

                Test:Equal(Test.Target(), nil, "the return value before the hook")
                Threads.HookedTarget(Test)
                Test:Equal(Test.Target(), nil, "the return value after a hooked call")
            end,
        },
        {
            Name = "finds the target of this hook",
            Level = "Strict",
            Expect = "two hooked functions each give their own original, also when one hook calls the other function first",
            Fix = "Store the target with each hook thread. One saved original for all hooks gives the wrong function, or nil after a hooked call inside a hook",
            Run = function(Test: Test)
                local First = Threads.OthTarget(Test)
                local Second = Closures.Wrap(Test, Closures.Echo("Other"))

                Threads.OthHook(Test, Second, function(...: any): ...any
                    return RootOf(Test, Second)(...)
                end)
                Threads.OthHook(Test, First, function(...: any): string
                    local Result = Second()

                    return `{tostring(Result)}, {tostring((RootOf(Test, First)(...)))}`
                end)
                Test:Equal(Second(), "Other", "the root result of the second function")
                Test:Equal(
                    First(),
                    "Other, Original",
                    "the root results of the second function and then of the first function"
                )
            end,
        },
    }),
}

return Definition
