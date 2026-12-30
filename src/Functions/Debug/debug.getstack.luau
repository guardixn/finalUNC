local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.getstack">
type Table = ExecutorTypes.Table

local Definition: Types.Definition = {
    Name = "debug.getstack",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "getstack" },
    Purpose = "Reads the local values of a function that runs now",
    Signature = "debug.getstack(Level: number, Index: number?): any",
    Cases = {
        {
            Name = "reads a parameter by index",
            Level = "Core",
            Expect = "slots 1 and 2 of level 1 are the first and the second parameter",
            Fix = "Read ci->base + index - 1. ci->func + index is wrong in a variadic function, because Luau moves its parameters",
            Run = function(Test: Test)
                local function Frame(Alpha: Table, Beta: Table, ...: any): (unknown, unknown, Table, Table)
                    local First, Second = Test.Target(1, 1), Test.Target(1, 2)

                    return First, Second, Alpha, Beta
                end

                local First, Second, Alpha, Beta = Frame({}, {}, "extra")

                Test:Equal(First, Alpha, "slot 1")
                Test:Equal(Second, Beta, "slot 2")
            end,
        },
        {
            Name = "reads a secret text of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, level 2 is a game function that calls this check, and one of its local values is the text that the server knows",
            Fix = "Read the CallInfo of the level and copy its registers, whoever compiled the function. A value that you saved when the function was compiled is not on the stack of the game",
            Run = function(Test: Test)
                local Result: unknown = nil

                Judge.Sealed(Test).Call(function(): ()
                    Result = Test.Target(2)
                end)

                local List = Test:Type(Result, "table", "the return value for level 2")

                Judge.CheckAnswer(Test, "Stack", Judge.Find(List, "Stack"), "the text from the stack")
            end,
        },
        {
            Name = "returns all slots without an index",
            Level = "Core",
            Expect = "the result is a table, with parameter 1 at key 1 and parameter 2 at key 2",
            Fix = "If argument 2 is missing, make a table and copy each slot from ci->base to the end of the frame",
            Run = function(Test: Test)
                local function Frame(Alpha: Table, Beta: Table, ...: any): (any, Table, Table)
                    local List = Test.Target(1)

                    return List, Alpha, Beta
                end

                local List, Alpha, Beta = Frame({}, {}, "extra")

                Test:Type(List, "table", "the return value")
                Test:Equal(List[1], Alpha, "entry 1")
                Test:Equal(List[2], Beta, "entry 2")
            end,
        },
        {
            Name = "contains the local variables",
            Level = "Core",
            Expect = "a table in a local variable is in the list, and it is the same table",
            Fix = "Copy all registers of the frame, not only the numparams parameters. Do not clone the values",
            Run = function(Test: Test)
                local function Frame(Alpha: string, ...: any): (any, Table, string)
                    local Box: Table = {}
                    local List = Test.Target(1)

                    return List, Box, Alpha
                end

                local List, Box = Frame(Values.RandomName())

                Test:Contains(List, Box, "the values at level 1")
            end,
        },
        {
            Name = "reads the caller at level 2",
            Level = "Core",
            Expect = "slot 1 of level 2 is the first parameter of the function that called the current function",
            Fix = "Use L->ci - level. Level 0 is your C function, level 1 is its caller and level 2 is the next one",
            Run = function(Test: Test)
                local function Leaf(Own: Table, ...: any): (unknown, Table)
                    local Value = Test.Target(2, 1)

                    return Value, Own
                end

                local function Parent(Token: Table, ...: any): (unknown, Table)
                    local Value = Leaf({})

                    return Value, Token
                end

                local Value, Token = Parent({})

                Test:Equal(Value, Token, "slot 1 of level 2")
            end,
        },
        {
            Name = "C function level raises an error",
            Level = "Core",
            Expect = "level 0 raises an error, and level 1 raises an error when pcall calls the function",
            Fix = "Check isLua(ci) before you read the frame. The slots of a C function are private values of the engine",
            Run = function(Test: Test)
                Test:Rejects("level 0", Test.Target, 0)
                Test:Rejects("level 1, which is pcall here", Test.Target, 1)
            end,
        },
        {
            Name = "nil does not move the later slots",
            Level = "Strict",
            Expect = "if parameter 1 is nil, key 1 is empty and key 2 is still parameter 2",
            Fix = "Use lua_rawseti with the real slot number. A list made with table.insert moves the later entries down",
            Run = function(Test: Test)
                local function Frame(Alpha: nil, Beta: Table, ...: any): (any, Table, nil)
                    local List = Test.Target(1)

                    return List, Beta, Alpha
                end

                local List, Beta = Frame(nil, {})

                Test:Type(List, "table", "the return value")
                Test:Equal(List[1], nil, "entry 1")
                Test:Equal(List[2], Beta, "entry 2")
            end,
        },
        {
            Name = "level past the end has no values",
            Level = "Strict",
            Expect = "level 10000 raises an error, or gives nil in some executors",
            Fix = "Compare the level with L->ci - L->base_ci before you use it. Without the check you read memory before the CallInfo array",
            Run = function(Test: Test)
                Test:GivesNone("level 10000", Test.Target, 10000)
            end,
        },
        {
            Name = "index out of range raises an error",
            Level = "Strict",
            Expect = "index 0 and an index past the frame each raise an error",
            Fix = "Compare index - 1 with L->top - ci->base as unsigned numbers, and call luaL_argerror. In a normal frame, the slot before ci->base holds the running function",
            Run = function(Test: Test)
                for _, Index: number in { 0, 256 } do
                    Test:Rejects(`slot {Index} of the function that runs this check`, Test.Target, 3, Index)
                end
            end,
        },
        {
            Name = "coroutine has its own levels",
            Level = "Strict",
            Expect = "in a new coroutine, level 1 is its body, and level 2 raises an error or gives nil",
            Fix = "Walk the CallInfo list of the thread that calls (L), not the list of the thread that resumed it",
            Run = function(Test: Test)
                local function Body(Token: Table, ...: any): (unknown, Table)
                    local Value = Test.Target(1, 1)

                    return Value, Token
                end

                local function Outside(...: any): unknown
                    return Test.Target(2)
                end

                local Value, Token = coroutine.wrap(Body)({})

                Test:Equal(Value, Token, "slot 1 of level 1")

                Test:GivesNone("level 2 of a coroutine", coroutine.wrap(Outside))
            end,
        },
        {
            Name = "each call of a recursion has its own values",
            Level = "Strict",
            Expect = "three calls deep, levels 1, 2 and 3 give the arguments of the last three calls",
            Fix = "Read the registers of the CallInfo at the level, and not the registers of the last call of the same function",
            Run = function(Test: Test)
                local Last: number = Values.RandomNumber()

                local function Climb(Depth: number, ...: any): ({ unknown }, number)
                    local List: { unknown }

                    if Depth == Last then
                        List = { Test.Target(1, 1), Test.Target(2, 1), Test.Target(3, 1) }
                    else
                        List = Climb(Depth - 1)
                    end

                    return List, Depth
                end

                Test:Same((Climb(Last + 4)), { Last, Last + 1, Last + 2 }, "slot 1 of levels 1 to 3")
            end,
        },
        {
            Name = "reads a suspended thread",
            Level = "Strict",
            Expect = "if the executor accepts a thread as first argument, slot 1 of level 1 is the parameter of its suspended function",
            Fix = "Read the CallInfo list of the given thread, and take the level and the index from arguments 2 and 3",
            Run = function(Test: Test)
                local Token: Table = {}
                local Thread: thread = coroutine.create(function(Value: Table, ...: any): Table
                    coroutine.yield()

                    return Value
                end)

                coroutine.resume(Thread, Token)

                local Success: boolean, Value: unknown = Test:Try(Test.Target, Thread, 1, 1)

                if not Success then
                    Test:Skip("this executor does not accept a thread here, which only some executors document")
                end

                Test:Equal(Value, Token, "slot 1 of the suspended function")
            end,
        },
    },
}

return Definition
