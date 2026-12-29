local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"debug.info">
type Function = ExecutorTypes.Function

local Absolute: Function = math.abs

local Definition: Types.Definition = {
    Name = "debug.info",
    Category = "Debug",
    Tier = "Standard",
    Purpose = "Returns facts about a function or about a level of the call stack",
    Signature = "debug.info(Target: (...any) -> ...any | number, Options: string): ...any",
    Cases = {
        {
            Name = "level 1 is the function that calls debug.info",
            Level = "Core",
            Expect = 'debug.info(1, "f") returns the function that runs now',
            Fix = "Put the function straight in the debug table. If a Luau wrapper replaces it, add 1 to the level, because the wrapper has its own CallInfo",
            Run = function(Test: Test)
                local function Current(...: any): Function
                    local Found = Test.Target(1, "f")

                    return Found
                end

                Test:Equal(Current(), Current, "the function at level 1")
            end,
        },
        {
            Name = "level 2 is the caller of that function",
            Level = "Core",
            Expect = 'debug.info(2, "f") returns the function that called the current function',
            Fix = "Level N is L->ci - N. Hide only the frames of the executor, never the frames of the script",
            Run = function(Test: Test)
                local function Leaf(...: any): Function
                    local Found = Test.Target(2, "f")

                    return Found
                end

                local function Middle(...: any): Function
                    local Found = Leaf()

                    return Found
                end

                Test:Equal(Middle(), Middle, "the function at level 2")
            end,
        },
        {
            Name = "results follow the order of the options",
            Level = "Core",
            Expect = '"na" returns the name, the parameter count and the variadic flag, and "an" returns the last two first',
            Fix = 'Return all results of the original debug.info. A wrapper that keeps one result loses the second value of "a"',
            Run = function(Test: Test)
                local function Sample(First: unknown, Second: unknown, ...: any): (unknown, unknown)
                    return First, Second
                end

                Test:Same(table.pack(Test.Target(Sample, "na")), table.pack("Sample", 2, true), 'the results of "na"')
                Test:Same(table.pack(Test.Target(Sample, "an")), table.pack(2, true, "Sample"), 'the results of "an"')
            end,
        },
        {
            Name = "level past the end returns no values",
            Level = "Core",
            Expect = 'debug.info(10000, "f") returns nothing, so loops that walk the stack can stop',
            Fix = "Return 0 when lua_getinfo returns 0. Do not raise an error and do not push nil",
            Run = function(Test: Test)
                Test:Equal(
                    select("#", Test.Target(10000, "f")),
                    0,
                    "the number of results for a level that does not exist"
                )
            end,
        },
        {
            Name = "source of a C function is [C]",
            Level = "Core",
            Expect = 'debug.info(math.abs, "s") returns "[C]"',
            Fix = "Read short_src from lua_getinfo. Check isC before you read the proto, because a C closure has none",
            Run = function(Test: Test)
                Test:Equal(Test.Target(Absolute, "s"), "[C]", "the source of math.abs")
            end,
        },
        {
            Name = "level gives the line that runs now",
            Level = "Strict",
            Expect = "two calls on two lines that follow each other differ by 1, and the function itself gives the line of its definition",
            Fix = "For a level, get the line from savedpc with luaG_getline. For a function, return linedefined",
            Run = function(Test: Test)
                local function Lines(...: any): (number, number)
                    local First = Test.Target(1, "l")
                    local Second = Test.Target(1, "l")

                    return First, Second
                end

                local First, Second = Lines()

                Test:Type(First, "number", "the current line")
                Test:Equal(Second, First + 1, "the line of the second call")
                Test:Equal(Test.Target(Lines, "l"), First - 1, "the line of the definition")
            end,
        },
        {
            Name = "pcall counts as a level",
            Level = "Strict",
            Expect = "below pcall, level 1 is the function, level 2 is pcall and level 3 is the function that called pcall",
            Fix = "Do not skip C frames when you walk L->ci. Scripts count pcall when they choose a level",
            Run = function(Test: Test)
                local function Inner(...: any): (Function, Function, Function)
                    local First = Test.Target(1, "f")
                    local Second = Test.Target(2, "f")
                    local Third = Test.Target(3, "f")

                    return First, Second, Third
                end

                local function Guard(...: any): { [any]: any }
                    local Results = table.pack(pcall(Inner))

                    return Results
                end

                Test:Same(Guard(), table.pack(true, Inner, pcall, Guard), "the functions at levels 1 to 3")
            end,
        },
        {
            Name = "coroutine has its own levels",
            Level = "Strict",
            Expect = "in a new coroutine, level 1 is its body and level 2 does not exist",
            Fix = "Walk the CallInfo list of the thread that calls (L), not the list of the main thread or of the thread that resumed it",
            Run = function(Test: Test)
                local function Body(...: any): (Function, number)
                    local Found, Count: number = Test.Target(1, "f"), select("#", Test.Target(2, "f"))

                    return Found, Count
                end

                local Found, Count: number = coroutine.wrap(Body)()

                Test:Equal(Found, Body, "the function at level 1")
                Test:Equal(Count, 0, "the number of results for level 2")
            end,
        },
        {
            Name = "reads a suspended thread",
            Level = "Strict",
            Expect = "with a thread as first argument, level 1 is its suspended Luau function, and a finished thread has no level 1",
            Fix = "If the first argument is a thread, call lua_getinfo on that thread and read the level from the second argument",
            Run = function(Test: Test)
                local function Body(...: any): ()
                    coroutine.yield()
                end

                local Thread: thread = coroutine.create(Body)

                coroutine.resume(Thread)
                Test:Equal(Test.Target(Thread, 1, "f"), Body, "the function at level 1 of the suspended thread")
                coroutine.resume(Thread)
                Test:Equal(select("#", Test.Target(Thread, 1, "f")), 0, "the number of results for a finished thread")
            end,
        },
        {
            Name = "bad arguments raise an error",
            Level = "Strict",
            Expect = "an unknown option, a repeated option, a negative level and a table as target each raise an error",
            Fix = "Keep the argument checks of the original db_info. A wrapper in pcall hides them",
            Run = function(Test: Test)
                Test:Rejects('the unknown option "z"', Test.Target, 1, "z")
                Test:Rejects('the repeated option "ff"', Test.Target, 1, "ff")
                Test:Rejects("the level -1", Test.Target, -1, "f")
                Test:Rejects("a table as target", Test.Target, {}, "f")
            end,
        },
    },
}

return Definition
