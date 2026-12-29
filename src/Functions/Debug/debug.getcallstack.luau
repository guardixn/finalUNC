local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"debug.getcallstack">
type Stack = { { func: ExecutorTypes.Function, currentline: number?, line: number? } }

local Definition: Types.Definition = {
    Name = "debug.getcallstack",
    Category = "Debug",
    Tier = "Extended",
    Aliases = { "getcallstack" },
    Purpose = "Returns the functions that run now, from the inner one to the outer one",
    Signature = "debug.getcallstack(Thread: thread?): {{func: (...any) -> ...any, currentline: number?}}",
    Cases = {
        {
            Name = "starts at the caller",
            Level = "Core",
            Expect = "entry 1 is the function that calls debug.getcallstack, and entry 2 is the function that called it",
            Fix = "Start at level 1, because level 0 is your own C function. Go from L->ci down to L->base_ci",
            Run = function(Test: Test)
                local function Inner(...: any): Stack
                    local List = Test.Target()

                    return List
                end

                local function Outer(...: any): Stack
                    local List = Inner()

                    return List
                end

                local List = Test:Type(Outer(), "table", "the return value")

                Test:Type(List[1], "table", "entry 1")
                Test:Type(List[2], "table", "entry 2")
                Test:Equal(List[1].func, Inner, "the field func of entry 1")
                Test:Equal(List[2].func, Outer, "the field func of entry 2")
            end,
        },
        {
            Name = "entries have the running line",
            Level = "Strict",
            Expect = "currentline of entry 1 is the line of the call",
            Fix = 'Call lua_getinfo with "l" and the level, and copy ar.currentline. Do not return linedefined',
            Run = function(Test: Test)
                local function Inner(...: any): (Stack, number)
                    local List, Line: number = Test.Target(), debug.info(1, "l")

                    return List, Line
                end

                local List, Line = Inner()

                Test:Type(List, "table", "the return value")
                Test:Type(List[1], "table", "entry 1")
                Test:Equal(List[1].currentline or List[1].line, Line, "the line of entry 1")
            end,
        },
        {
            Name = "contains C functions",
            Level = "Strict",
            Expect = "below pcall, entry 1 is the function, entry 2 is pcall without a line, and entry 3 is the function that called pcall",
            Fix = "Add C frames too, but leave currentline empty for them, because they have no savedpc",
            Run = function(Test: Test)
                local function Inner(...: any): Stack
                    local List = Test.Target()

                    return List
                end

                local function Guard(...: any): unknown
                    local _, List: unknown = pcall(Inner)

                    return List
                end

                local List = Test:Type(Guard(), "table", "the return value")

                local Functions: { ExecutorTypes.Function } = { Inner, pcall, Guard }

                for Position: number, v: ExecutorTypes.Function in Functions do
                    Test:Type(List[Position], "table", `entry {Position}`)
                    Test:Equal(List[Position].func, v, `the field func of entry {Position}`)
                end

                Test:OneOf(List[2].currentline or List[2].line or -1, { -1 }, "the line of pcall, or -1 if it is nil")
            end,
        },
        {
            Name = "coroutine has its own stack",
            Level = "Strict",
            Expect = "in a new coroutine, the list has one entry, its body",
            Fix = "Walk the CallInfo list of the thread that calls (L). Do not add the frames of the thread that resumed it",
            Run = function(Test: Test)
                local function Body(...: any): Stack
                    local List = Test.Target()

                    return List
                end

                local List = Test:Type(coroutine.wrap(Body)(), "table", "the return value")

                Test:Equal(#List, 1, "the number of entries")
                Test:Equal(List[1].func, Body, "the field func of entry 1")
            end,
        },
        {
            Name = "handles a deep recursion",
            Level = "Strict",
            Expect = "50 calls deep, entries 1 to 51 are all the recursive function",
            Fix = "Do not stop after a fixed number of levels, and set each entry in the table before you make the next one",
            Run = function(Test: Test)
                local function Climb(Depth: number, ...: any): Stack
                    if Depth == 0 then
                        return (Test.Target())
                    end

                    return (Climb(Depth - 1))
                end

                local List = Test:Type(Climb(50), "table", "the return value")

                for Position = 1, 51 do
                    Test:Type(List[Position], "table", `entry {Position}`)
                    Test:Equal(List[Position].func, Climb, `the field func of entry {Position}`)
                end

                Test:Differs(List[52] and List[52].func, Climb, "the field func of entry 52")
            end,
        },
        {
            Name = "goes on through a hook of oth.hook",
            Level = "Strict",
            Expect = "in a hook from oth.hook, the list has the hook and also the function that called the hooked target",
            Fix = "The hook runs on its own thread, so L->ci ends at the hook. When you reach the end, continue with the thread that oth.get_original_thread gives",
            Run = function(Test: Test)
                local Hook, Unhook = Test:Need("oth.hook"), Test:Need("oth.unhook")
                local Target = Test:Need("newcclosure")(function(...: any): string
                    return "original"
                end)
                local Functions: { ExecutorTypes.Function } = {}

                local function Action(...: any): string
                    for _, v in Test.Target() do
                        table.insert(Functions, v.func)
                    end

                    return "hooked"
                end

                local function Caller(...: any): string
                    local Result = Target()

                    return Result
                end

                Test:Defer(function()
                    Unhook(Target)
                end)
                Hook(Target, Action)

                if Caller() ~= "hooked" then
                    Test:Skip("oth.hook does not hook a function from newcclosure, so the check has no hook to look at")
                end

                Test:Contains(Functions, Action, "the functions in the list")
                Test:Contains(Functions, Caller, "the functions in the list")
            end,
        },
        {
            Name = "reads a suspended thread",
            Level = "Strict",
            Expect = "if the executor accepts a thread, the list has the body of that thread and not the function that makes the call",
            Fix = "Walk the CallInfo list of the given thread. Its level 0 can be the C function that yielded",
            Run = function(Test: Test)
                local function Body(...: any): ()
                    coroutine.yield()
                end

                local function Current(Thread: thread, ...: any): (boolean, unknown)
                    local Success: boolean, List: unknown = pcall(Test.Target, Thread)

                    return Success, List
                end

                local Thread: thread = coroutine.create(Body)

                coroutine.resume(Thread)

                local Success: boolean, List: unknown = Current(Thread)

                if not Success then
                    Test:Skip("this executor does not accept a thread here, which only some executors document")
                end

                local Functions: { unknown } = {}

                for Position: number, v: unknown in Test:Type(List, "table", "the return value") do
                    Functions[Position] = Test:Type(v, "table", `entry {Position}`).func
                end

                Test:Contains(Functions, Body, "the functions of the suspended thread")
                Test:Lacks(Functions, Current, "the functions of the suspended thread")
            end,
        },
    },
}

return Definition
