local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getoriginalenv">

local Definition: Types.Definition = {
    Name = "getoriginalenv",
    Category = "Environment",
    Tier = "Optional",
    Lane = "Hooks",
    Purpose = "Returns the globals without the hooks that scripts installed later",
    Signature = "getoriginalenv(Target: any?): any",
    Cases = {
        {
            Name = "functions run without a later hook",
            Level = "Core",
            Expect = "string.packsize from the result runs its original code while the normal string.packsize has a hook",
            Fix = "Clone each function when the executor starts, before any script runs. If the copy holds the same closure as the normal globals, a hook changes both",
            Run = function(Test: Test)
                local Hook, Restore = Hooks.Need(Test), Test:Find("restorefunction")
                local Target, Value: number = ("").packsize, Values.RandomNumber()
                local Old = Hook(Target, function(): number
                    return Value
                end)

                Test:Defer(function(): ()
                    if not Restore or not pcall(Restore, Target) then
                        Hook(Target, Old)
                    end
                end)
                Test:Equal(("i4"):packsize(), Value, "the result of the hooked function")
                Test:Equal(Test.Target().string.packsize("i4"), 4, "the result of string.packsize from the copy")
            end,
        },
        {
            Name = "gives usable globals",
            Level = "Strict",
            Expect = "the result has the Luau libraries and the real game object",
            Fix = "Clone the globals of the executor, with each library table in it, and return that copy",
            Run = function(Test: Test)
                local Result = Test:Type(Test.Target(), "table", "the return value")

                Test:Type(Result.string, "table", "the string library in the result")
                Test:Equal(Result.string.rep("ab", 2), "abab", "the result of string.rep")
                Test:Equal(Result.game, game, "game in the result")
            end,
        },
    },
}

return Definition
