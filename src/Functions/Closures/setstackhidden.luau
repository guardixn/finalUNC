local Closures = require("@finalUNC/Support/Closures/Closures")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"setstackhidden">
type Function = ExecutorTypes.Function

local MostLevels: number = 12

local function NewStack(Inner: Function): { Hidden: Function, Outer: Function }
    local Calls: number = 0

    local function FinalHiddenFrame(): ...any
        Calls += 1

        local Results = table.pack(Inner())

        return table.unpack(Results, 1, Results.n)
    end

    local function FinalOuterFrame(): ...any
        Calls += 1

        local Results = table.pack(FinalHiddenFrame())

        return table.unpack(Results, 1, Results.n)
    end

    return {
        Hidden = FinalHiddenFrame,
        Outer = FinalOuterFrame,
    }
end

local function ReadLevels(Info: (Level: number, Options: string) -> ...any): { Function }
    local Found: { Function } = {}

    for Level = 1, MostLevels do
        local Running: Function? = Info(Level, "f")

        if Running then
            table.insert(Found, Running)
        end
    end

    return Found
end

local function Hide(Test: Test, Target: Function): ()
    Test:Defer(function()
        pcall(Test.Target, Target, false)
    end)
    Test:Runs("setstackhidden(Function, true)", Test.Target, Target, true)
end

local Definition: Types.Definition = {
    Name = "setstackhidden",
    Category = "Closures",
    Tier = "Standard",
    Aliases = { "sethiddenstack" },
    Purpose = "Hides a function from the call stack, so stack functions skip it",
    Signature = "setstackhidden(Target: ((...any) -> ...any) | number, Hidden: boolean): ()",
    Cases = {
        {
            Name = "debug.info does not find the function",
            Level = "Core",
            Expect = "debug.info of a game script gives the hidden function for no stack level, in the first call and in the next call",
            Fix = "Mark the closure and skip marked frames where lua_getinfo looks up a level. Keep the mark after the call ends",
            Run = function(Test: Test)
                local Info = Witness.Game(Test).debug.info
                local Stack = NewStack(function(): { Function }
                    local Found: { Function } = ReadLevels(Info)

                    return Found
                end)

                Test:Contains(Stack.Outer(), Stack.Hidden, "the call stack before setstackhidden")
                Hide(Test, Stack.Hidden)

                for _, v: string in { "first", "second" } do
                    Test:Lacks(
                        Test:Runs(`the {v} call with a hidden function`, Stack.Outer),
                        Stack.Hidden,
                        `the call stack in the {v} call`
                    )
                end
            end,
        },
        {
            Name = "false shows the function again",
            Level = "Core",
            Expect = "after setstackhidden(Function, false), the function is at level 2 again",
            Fix = "Read the second argument and clear the mark when it is false",
            Run = function(Test: Test)
                local Info = Witness.Game(Test).debug.info
                local Stack = NewStack(function(): Function
                    return (Info(2, "f"))
                end)

                Hide(Test, Stack.Hidden)
                Test:Differs(Stack.Outer(), Stack.Hidden, "the function at level 2 while it is hidden")
                Test:Runs("setstackhidden(Function, false)", Test.Target, Stack.Hidden, false)
                Test:Equal(Stack.Outer(), Stack.Hidden, "the function at level 2 after it is shown again")
            end,
        },
        {
            Name = "debug.traceback does not name the function",
            Level = "Core",
            Expect = "the traceback text has the name of the function before the call and not after it",
            Fix = "Filter in lua_getinfo and not only in debug.info. debug.traceback walks the levels with lua_getinfo too",
            Run = function(Test: Test)
                local ReadText = Witness.Game(Test).debug.traceback
                local Stack = NewStack(function(): string
                    return ReadText()
                end)

                if not string.find(Stack.Outer(), "FinalHiddenFrame", 1, true) then
                    Test:Skip("debug.traceback does not show function names here")
                end

                Hide(Test, Stack.Hidden)
                Test:Equal(
                    string.match(Stack.Outer(), "FinalHiddenFrame"),
                    nil,
                    "the name of the hidden function in the traceback"
                )
            end,
        },
        {
            Name = "the next caller takes its level",
            Level = "Strict",
            Expect = "level 1 is the running function and level 2 is the caller of the hidden function",
            Fix = "Count only visible frames when you look up a level. If you return nothing for the hidden level, the hole shows that something is hidden",
            Run = function(Test: Test)
                local function Inner(): (Function, Function)
                    return debug.info(1, "f"), (debug.info(2, "f"))
                end

                local Stack = NewStack(Inner)

                Hide(Test, Stack.Hidden)
                Closures.Gives(
                    Test,
                    "the functions at level 1 and level 2",
                    table.pack(Inner, Stack.Outer),
                    Stack.Outer
                )
            end,
        },
        {
            Name = "getfenv skips the function",
            Level = "Strict",
            Expect = "getfenv(2) does not give the environment of the hidden function",
            Fix = "getfenv finds its level with lua_getinfo. Put the filter there and not in a hook on debug.info",
            Run = function(Test: Test)
                local Stack = NewStack(function(): Closures.Environment
                    return getfenv(2)
                end)

                local Environment: Closures.Environment = setmetatable({}, {
                    __index = getfenv(),
                })

                setfenv(Stack.Hidden, Environment)
                Test:Equal(Stack.Outer(), Environment, "getfenv(2) before setstackhidden")
                Hide(Test, Stack.Hidden)
                Test:Differs(Stack.Outer(), Environment, "getfenv(2) with the hidden function")
            end,
        },
        {
            Name = "error positions skip the function",
            Level = "Strict",
            Expect = 'error("boom", 2) below the hidden function gives exactly "boom" when pcall is the next caller',
            Fix = "luaL_where uses lua_getinfo with the level. With the filter there, level 2 is pcall, which has no line, so the message gets no position",
            Run = function(Test: Test)
                local Stack = NewStack(function(): never
                    error("boom", 2)
                end)

                Test:Differs(
                    Test:Rejects("the function before setstackhidden", Stack.Hidden),
                    "boom",
                    "the error text before setstackhidden"
                )
                Hide(Test, Stack.Hidden)
                Test:Equal(
                    Test:Rejects("the hidden function", Stack.Hidden),
                    "boom",
                    "the error text with the hidden function"
                )
            end,
        },
        {
            Name = "accepts a stack level",
            Level = "Strict",
            Expect = "setstackhidden(1, true) hides the function that calls it, or the caller of that function in executors that count from 0",
            Fix = "Accept a number as the first argument and find the function with lua_getinfo. Luau counts the caller of a C function as level 1. Athena counts it as level 0. Say in your docs which rule you use",
            Run = function(Test: Test)
                local Set, Missing: number = Test.Target, 0

                local function Inner(): { Function }
                    Set(1, true)

                    local Found: { Function } = ReadLevels(debug.info)

                    return Found
                end

                local Stack = NewStack(Inner)
                local Candidates: { Function } = { Inner, Stack.Hidden }

                for _, v: Function in Candidates do
                    Test:Defer(function()
                        pcall(Set, v, false)
                    end)
                end

                local Found = Test:Runs("a function that calls setstackhidden(1, true)", Stack.Outer)

                for _, v: Function in Candidates do
                    Missing += table.find(Found, v) and 0 or 1
                end

                Test:Contains(Found, Stack.Outer, "the call stack")
                Test:Equal(Missing, 1, "how many of the two inner functions the call stack does not show")
            end,
        },
        {
            Name = "hides newcclosure functions",
            Level = "Strict",
            Expect = "no stack level gives a hidden function that newcclosure made",
            Fix = "Store the mark for each Closure pointer, so it works without a proto. C frames are visible in debug.info too",
            Run = function(Test: Test)
                local Wrapped = Closures.Wrap(Test, function(): { Function }
                    local Found: { Function } = ReadLevels(debug.info)

                    return Found
                end)

                if not table.find(Wrapped(), Wrapped) then
                    Test:Skip("debug.info does not show newcclosure functions here")
                end

                Hide(Test, Wrapped)
                Test:Lacks(Test:Runs("a call of the hidden wrapper", Wrapped), Wrapped, "the call stack")
            end,
        },
        {
            Name = "a hidden function works as before",
            Level = "Strict",
            Expect = "arguments, results, yields and errors of a hidden function do not change",
            Fix = "Change only the code that looks up stack levels. Do not remove the CallInfo of the function and do not wrap the function",
            Run = function(Test: Test)
                local Object: { unknown } = {}
                local Calls: number = 0

                local function Target(First: unknown, ...: any): ...any
                    Calls += 1

                    if First == Object then
                        error(Object)
                    end

                    return coroutine.yield(First), ...
                end

                local Thread: thread = coroutine.create(function(...: any): ...any
                    return Target(...)
                end)

                Hide(Test, Target)
                Test:Same(
                    table.pack(coroutine.resume(Thread, 1, nil, 3)),
                    table.pack(true, 1),
                    "the values of the yield"
                )
                Test:Same(
                    table.pack(coroutine.resume(Thread, 2)),
                    table.pack(true, 2, nil, 3),
                    "the results after the resume"
                )
                Test:Equal(
                    Test:Rejects("a hidden function that raises a table", Target, Object),
                    Object,
                    "the error value"
                )
            end,
        },
        {
            Name = "returns nothing",
            Level = "Strict",
            Expect = "the call has no return value",
            Fix = "Return 0 from the C function",
            Run = function(Test: Test)
                local Target = Closures.Echo("value")

                Closures.Gives(
                    Test,
                    "the results of setstackhidden(Function, true)",
                    table.pack(),
                    Test.Target,
                    Target,
                    true
                )
                Closures.Gives(
                    Test,
                    "the results of setstackhidden(Function, false)",
                    table.pack(),
                    Test.Target,
                    Target,
                    false
                )
            end,
        },
        {
            Name = "rejects bad targets",
            Level = "Strict",
            Expect = "nil, a string, a table and a negative level raise an error",
            Fix = "Accept only LUA_TFUNCTION and LUA_TNUMBER, and check that the level is not negative and exists",
            Run = function(Test: Test)
                Test:Rejects("setstackhidden with nil", Test.Target, nil, true)
                Test:Rejects("setstackhidden with a string", Test.Target, "print", true)
                Test:Rejects("setstackhidden with a table", Test.Target, {}, true)
                Test:Rejects("setstackhidden with level -1", Test.Target, -1, true)
            end,
        },
    },
}

return Definition
