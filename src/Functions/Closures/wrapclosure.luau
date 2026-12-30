local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Hooks = require("@finalUNC/Support/Closures/Hooks")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"wrapclosure">
type Function = ExecutorTypes.Function

local function Wrap(Test: Test, Target: Function, What: string): Function
    return Test:Type(Test:Runs(`wrapclosure with {What}`, Test.Target, Target), "function", `the wrapper of {What}`)
end

local Definition: Types.Definition = {
    Name = "wrapclosure",
    Category = "Closures",
    Tier = "Optional",
    Aliases = { "wrap_closure" },
    Purpose = "Wraps a function in a new function of the same type, C for C and Luau for Luau",
    Signature = "wrapclosure<A..., R...>(Target: (A...) -> R...): (A...) -> R...",
    Cases = {
        {
            Name = "keeps the type of the function",
            Level = "Core",
            Expect = "for debug.info of a game script, the wrapper of string.reverse is a C function, and the wrapper of a Luau function is a Luau function",
            Fix = "Read isC of the target. Use newcclosure for a C function and newlclosure for a Luau function",
            Run = function(Test: Test)
                local Native = Wrap(Test, Hooks.Method, "string.reverse")
                local Luau = Wrap(Test, Closures.Echo("value"), "a Luau function")
                local Game = Witness.Game(Test)

                Test:Rejects("the wrapper of string.reverse with a table", Native, {})
                Closures.Gives(Test, "the result of the wrapper of string.reverse", table.pack("cba"), Native, "abc")
                Test:True(Witness.IsNative(Game, Native), "whether the wrapper of string.reverse is a C function")
                Test:False(Witness.IsNative(Game, Luau), "whether the wrapper of a Luau function is a C function")
            end,
        },
        {
            Name = "passes all values",
            Level = "Core",
            Expect = "the wrapper gives the results of the function, with nil in the middle and at the end",
            Fix = "Call the target with the real number of arguments and return all results (LUA_MULTRET)",
            Run = function(Test: Test)
                local Native = Wrap(Test, Closures.Natives.Absolute, "math.abs")
                local Luau = Wrap(Test, Closures.Echo("value"), "a Luau function")

                Closures.Gives(Test, "the result of the wrapper of math.abs for -3", table.pack(3), Native, -3)
                Closures.Gives(
                    Test,
                    "the results of the wrapper of a Luau function",
                    table.pack("value", nil, 2, nil),
                    Luau,
                    nil,
                    2,
                    nil
                )
            end,
        },
        {
            Name = "makes a new function",
            Level = "Core",
            Expect = "the wrapper of a Luau function is not the function itself",
            Fix = "Do not return the argument, because a hook on the wrapper would then also change the function",
            Run = function(Test: Test)
                local Target = Closures.Echo("value")

                Test:Differs(Wrap(Test, Target, "a Luau function"), Target, "the wrapper")
            end,
        },
        {
            Name = "a yield goes through",
            Level = "Strict",
            Expect = "task.wait works in a wrapped Luau function, and the results arrive after the wait",
            Fix = "A Luau wrapper that calls its target with a normal CALL instruction can yield without more code",
            Run = function(Test: Test)
                local Wrapped = Wrap(Test, function(Value: unknown): (unknown, string)
                    task.wait()

                    return Value, "after"
                end, "a Luau function")

                Closures.Gives(Test, "the results after task.wait", table.pack(5, "after"), Wrapped, 5)
            end,
        },
    },
}

return Definition
