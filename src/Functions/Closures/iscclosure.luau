local Closures = require("@finalUNC/Support/Closures/Closures")
local Compile = require("@finalUNC/Support/Closures/Compile")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"iscclosure">

local Definition: Types.Definition = {
    Name = "iscclosure",
    Category = "Closures",
    Tier = "Standard",
    Purpose = "Tells whether a function is native code",
    Signature = "iscclosure(Target: (...any) -> ...any): boolean",
    Cases = {
        {
            Name = "true for native functions",
            Level = "Core",
            Expect = "true for math.abs, string.len and the engine method game.GetService",
            Fix = "Read isC of the Closure and push it with lua_pushboolean. Do not push 1 or 0 as a number",
            Run = function(Test: Test)
                Test:True(Test.Target(Closures.Natives.Absolute), "the result for math.abs")
                Test:True(Test.Target(string.len), "the result for string.len")
                Test:True(Test.Target(game.GetService), "the result for game.GetService")
            end,
        },
        {
            Name = "false for Luau functions",
            Level = "Core",
            Expect = "false for a normal function and for a function with a variable number of arguments",
            Fix = "Read isC of the Closure. Return false and not nil",
            Run = function(Test: Test)
                Test:False(Test.Target(Closures.NewSum(1, 2, 3, 4, 5)), "the result for a normal function")
                Test:False(Test.Target(Closures.Echo("value")), "the result for a variadic function")
            end,
        },
        {
            Name = "agrees with a game script",
            Level = "Core",
            Expect = "for native functions, functions of the script and a function from newcclosure, the answer is the one that debug.info of a game script gives with the source [C]",
            Fix = "Read isC of the Closure that you get. A list of your own wrappers says what a function should be, and not what it is",
            Run = function(Test: Test)
                Closures.AgreesWithGame(Test, true)
            end,
        },
        {
            Name = "true for newcclosure functions",
            Level = "Core",
            Expect = "true for a function that newcclosure made, and false for the function inside",
            Fix = "newcclosure must make a real C closure. Then isC is right and iscclosure needs no list of exceptions",
            Run = function(Test: Test)
                local Target = Closures.Echo("value")

                Test:True(Test.Target(Closures.Wrap(Test, Target)), "the result for the wrapper")
                Test:False(Test.Target(Target), "the result for the wrapped function")
            end,
        },
        {
            Name = "true for coroutine.wrap functions",
            Level = "Strict",
            Expect = "true for the function that coroutine.wrap returns, because the VM makes a C closure for it",
            Fix = "Read isC. A list of known library functions misses C closures that the VM makes later",
            Run = function(Test: Test)
                Test:True(
                    Test.Target(Closures.Native.Make(Test, Closures.Echo("value"))),
                    "the result for a coroutine.wrap function"
                )
            end,
        },
        {
            Name = "ignores the chunk name",
            Level = "Strict",
            Expect = "false for a Luau function whose source name is [C]",
            Fix = 'Do not compare the source from debug.info with "[C]". A script can load a chunk with the name "=[C]". Read isC',
            Run = function(Test: Test)
                local Target: ExecutorTypes.Function = Compile.Need(Test, "return function() end", "=[C]")()

                if debug.info(Target, "s") ~= "[C]" then
                    Test:Skip("this executor changes the chunk name, so the source name is not [C]")
                end

                Test:False(Test.Target(Target), "the result for a Luau function with the source [C]")
            end,
        },
        {
            Name = "ignores the environment",
            Level = "Strict",
            Expect = "false for a Luau function after setfenv gave it an empty environment",
            Fix = "Do not use setfenv or getfenv to find the type. Both depend on the environment and not on the type of the closure",
            Run = function(Test: Test)
                local Target = Closures.Echo("value")

                setfenv(Target, {})
                Test:False(Test.Target(Target), "the result for a function with an empty environment")
            end,
        },
        {
            Name = "never true for other values",
            Level = "Strict",
            Expect = "false or an error for nil, a number, a string and a table",
            Fix = "Check the type with luaL_checktype(L, 1, LUA_TFUNCTION) before you read the closure. Without the check, you read isC from the memory of another object",
            Run = function(Test: Test)
                Closures.NeverTrue(Test)
            end,
        },
    },
}

return Definition
