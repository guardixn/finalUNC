local Closures = require("@finalUNC/Support/Closures")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"comparefunctions">

local Definition: Types.Definition = {
    Name = "comparefunctions",
    Category = "Closures",
    Tier = "Extended",
    Aliases = { "comparefunction" },
    Purpose = "Tells whether two functions have the same code and the same captured values",
    Signature = "comparefunctions(First: (...any) -> ...any, Second: (...any) -> ...any): boolean",
    Cases = {
        {
            Name = "true for one function",
            Level = "Core",
            Expect = "true when both arguments are the same Luau function or the same C function",
            Fix = "Compare the Closure pointers first, and push true when they are equal. This path must also accept C functions",
            Run = function(Test: Test)
                local Target: (...any) -> ...any = Closures.Echo("value")

                Test:True(Test.Target(Target, Target), "the result for one Luau function")
                Test:True(
                    Test.Target(Closures.Natives.Absolute, Closures.Natives.Absolute),
                    "the result for math.abs and math.abs"
                )
            end,
        },
        {
            Name = "false for different code",
            Level = "Core",
            Expect = "false for two Luau functions from different source lines",
            Fix = "Compare the proto pointers in l.p. Return false and not nil",
            Run = function(Test: Test)
                Test:False(
                    Test.Target(Closures.Echo("value"), Closures.NewHook("value")),
                    "the result for two different Luau functions"
                )
            end,
        },
        {
            Name = "false for two functions on one line",
            Level = "Strict",
            Expect = "false for two different functions that start on the same source line",
            Fix = "Compare the proto pointers in l.p. The source name and the line can be equal for different functions",
            Run = function(Test: Test)
                local Pair: { any } = {
                    function(): number
                        return 1
                    end,
                    function(): number
                        return 2
                    end,
                }

                Test:False(Test.Target(Pair[1], Pair[2]), "the result for two functions on one line")
            end,
        },
        {
            Name = "false for other captured values",
            Level = "Strict",
            Expect = "false for two closures of one source line that hold different values",
            Fix = "Both closures have the same proto, so compare each entry of uprefs too, or compare the Closure pointers. All public docs agree on this result",
            Run = function(Test: Test)
                Test:False(
                    Test.Target(Closures.Echo("first"), Closures.Echo("second")),
                    "the result for two closures with different values"
                )
            end,
        },
        {
            Name = "false for different C functions",
            Level = "Strict",
            Expect = "false for math.abs and math.sqrt, and false for a C function and a Luau function",
            Fix = "Check isC of both closures before you read the union. For two C closures compare c.f, because l.p is not a proto there",
            Run = function(Test: Test)
                Test:False(
                    Test.Target(Closures.Natives.Absolute, Closures.Natives.Root),
                    "the result for math.abs and math.sqrt"
                )
                Test:False(
                    Test.Target(Closures.Natives.Absolute, Closures.Echo("value")),
                    "the result for a C function and a Luau function"
                )
            end,
        },
        {
            Name = "gives one answer for a copy",
            Level = "Strict",
            Expect = "true or false for a function and its copy, and the same answer in both orders. The docs of the executors differ here",
            Fix = "Athena and Velocity compare the code and the captured values, so a copy is equal. Real and Madium compare the Closure pointers, so it is not. Choose one rule and return a boolean",
            Run = function(Test: Test)
                local Target: (...any) -> ...any = Closures.Echo("value")
                local Copy: (...any) -> ...any = Closures.Copy(Test, Target)
                local Result = Test:Type(Test.Target(Target, Copy), "boolean", "the result for a function and its copy")

                Test:Equal(Test.Target(Copy, Target), Result, "the result in the opposite order")
                Test:Note(`this executor says {Result and "equal" or "not equal"} for a function and its copy`)
            end,
        },
    },
}

return Definition
