local Closures = require("@finalUNC/Support/Closures")
local Hooks = require("@finalUNC/Support/Hooks")
local Memory = require("@finalUNC/Support/Memory")
local Proof = require("@finalUNC/Support/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isnewcclosure">

local function DropWrappers(Test: Test): ()
    for _ = 1, 500 do
        Closures.Wrap(Test, Closures.Echo("value"))
    end
end

local Definition: Types.Definition = {
    Name = "isnewcclosure",
    Category = "Closures",
    Tier = "Extended",
    Aliases = { "iscustomcclosure", "is_new_c_closure" },
    Purpose = "Tells whether newcclosure made the function",
    Signature = "isnewcclosure(Target: (...any) -> ...any): boolean",
    Cases = Proof.BeforeEach(Closures.NeedNative, {
        {
            Name = "true for newcclosure functions",
            Level = "Core",
            Expect = "true for a function that newcclosure returned",
            Fix = "Register each wrapper in newcclosure, or compare c.f with your generic newcclosure handler",
            Run = function(Test: Test)
                Test:True(Test.Target(Closures.Wrap(Test, Closures.Echo("value"))), "the result for a wrapper")
            end,
        },
        {
            Name = "false for native functions",
            Level = "Core",
            Expect = "false for math.abs and for the engine method game.GetService",
            Fix = "A C closure alone is not enough. Look for the wrapper entry and return false when there is none",
            Run = function(Test: Test)
                Test:False(Test.Target(Closures.Natives.Absolute), "the result for math.abs")
                Test:False(Test.Target(game.GetService), "the result for game.GetService")
            end,
        },
        {
            Name = "false for Luau functions",
            Level = "Core",
            Expect = "false for a Luau function, also after newcclosure wrapped it",
            Fix = "Register the wrapper and not the function that it wraps",
            Run = function(Test: Test)
                local Target: (...any) -> ...any = Closures.Echo("value")

                Test:False(Test.Target(Target), "the result for a Luau function")
                Closures.Wrap(Test, Target)
                Test:False(Test.Target(Target), "the result for a Luau function that has a wrapper")
            end,
        },
        {
            Name = "false for coroutine.wrap functions",
            Level = "Strict",
            Expect = "false for a C closure that the script made without newcclosure",
            Fix = "Do not combine iscclosure and isexecutorclosure. A function from coroutine.wrap can pass both. Check for your own handler",
            Run = function(Test: Test)
                Test:False(
                    Test.Target(Closures.Native.Make(Test, Closures.Echo("value"))),
                    "the result for a coroutine.wrap function"
                )
            end,
        },
        {
            Name = "right again after a hook and a restore",
            Level = "Strict",
            Expect = "true for a wrapper and false for a C function, after hookfunction and restorefunction",
            Fix = "hookfunction often uses the same handler as newcclosure. Put the old c.f and the old wrapper entry back in restorefunction",
            Run = function(Test: Test)
                local Restore = Test:Need("restorefunction")
                local Wrapped: (...any) -> ...any = Closures.Wrap(Test, Closures.Echo("old"))
                local Native: (...any) -> ...any = Closures.Native.Make(Test, Closures.Echo("old"))

                for _, v: (...any) -> ...any in { Wrapped, Native } do
                    Hooks.Replace(Test, v, Closures.NewHook("new"))
                    Hooks.NeedResult(Test, v, 5, "new")

                    if not pcall(Restore, v) or (v(5)) ~= "old" then
                        Test:Skip("this check also needs a restorefunction that works")
                    end
                end

                Test:True(Test.Target(Wrapped), "the result for the wrapper after the restore")
                Test:False(Test.Target(Native), "the result for the C function after the restore")
            end,
        },
        {
            Name = "new functions do not count as wrappers",
            Level = "Strict",
            Expect = "after 500 wrappers are gone and their memory is free, none of 3000 new functions counts as a wrapper",
            Fix = "The allocator uses the address of a dead closure again. Remove the wrapper entry when the collector frees the closure",
            Run = function(Test: Test)
                local Wrong: number = 0

                DropWrappers(Test)
                Memory.Collect(Test)

                for _ = 1, 1000 do
                    local Native = coroutine.wrap(Closures.Natives.Absolute)

                    for _, v: (...any) -> ...any in { Native, Closures.Echo("free"), Closures.NewHook("free") } do
                        if Test.Target(v) ~= false then
                            Wrong += 1
                        end
                    end
                end

                Test:Equal(Wrong, 0, "the number of new functions that count as wrappers")
            end,
        },
        {
            Name = "never true for other values",
            Level = "Strict",
            Expect = "false or an error for nil, a number, a string and a table",
            Fix = "Check the type with luaL_checktype(L, 1, LUA_TFUNCTION) before you look for an entry. Most executors raise the error. A plain false is also correct",
            Run = function(Test: Test)
                Closures.NeverTrue(Test)
            end,
        },
    }),
}

return Definition
