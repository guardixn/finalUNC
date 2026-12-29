local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"debug.isvalidlevel">

local Definition: Types.Definition = {
    Name = "debug.isvalidlevel",
    Category = "Debug",
    Tier = "Extended",
    Aliases = { "debug.validlevel", "isvalidlevel", "validlevel" },
    Purpose = "Tells if a level of the call stack exists",
    Signature = "debug.isvalidlevel(Level: number, Thread: thread?): boolean",
    Cases = {
        {
            Name = "separates valid and invalid levels",
            Level = "Core",
            Expect = "level 1 gives true and level 100000 gives false",
            Fix = "Return true if the level is smaller than L->ci - L->base_ci. For a level past the end, return false and not an error",
            Run = function(Test: Test)
                Test:Equal(Test.Target(1), true, "the result for level 1")
                Test:Equal(Test.Target(100000), false, "the result for level 100000")
            end,
        },
        {
            Name = "coroutine has only its own levels",
            Level = "Core",
            Expect = "in a new coroutine, level 1 gives true and level 2 gives false",
            Fix = "Count the CallInfo entries of the thread that calls (L). Level 0 is your own C function, so do not count from 0",
            Run = function(Test: Test)
                local First, Second = coroutine.wrap(function(...: any): (boolean, boolean)
                    local First, Second = Test.Target(1), Test.Target(2)

                    return First, Second
                end)()

                Test:Equal(First, true, "the result for level 1")
                Test:Equal(Second, false, "the result for level 2")
            end,
        },
        {
            Name = "agrees with debug.info",
            Level = "Strict",
            Expect = "for levels 1 to 30, the result is true exactly when debug.info finds a function",
            Fix = "Use the same count of levels as debug.info, with C functions such as pcall and without the hidden functions",
            Run = function(Test: Test)
                for Position = 1, 30 do
                    Test:Equal(
                        Test.Target(Position),
                        debug.info(Position, "f") ~= nil,
                        `the result for level {Position}`
                    )
                end
            end,
        },
        {
            Name = "counts each call",
            Level = "Strict",
            Expect = "five more nested calls make exactly five more valid levels",
            Fix = "Compute the limit from L->ci at each call. Do not use a fixed limit such as 200, and do not save the depth",
            Run = function(Test: Test)
                local function Climb(Depth: number, ...: any): number
                    if Depth > 0 then
                        return (Climb(Depth - 1))
                    end

                    local Count: number = 0

                    while Count < 1000 and Test.Target(Count + 1) == true do
                        Count += 1
                    end

                    return Count
                end

                Test:Equal(Climb(5) - Climb(0), 5, "the number of new valid levels")
            end,
        },
        {
            Name = "negative level is not valid",
            Level = "Strict",
            Expect = "level -1 gives false or an error",
            Fix = "Check that the level is not below 0. Without the check, L->ci - level points after the current CallInfo",
            Run = function(Test: Test)
                local Success: boolean, Result: unknown = Test:Try(Test.Target, -1)

                Test:Equal(Success and Result, false, "the result for level -1 (an error is also correct)")
            end,
        },
    },
}

return Definition
