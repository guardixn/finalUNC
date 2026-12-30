local Debug = require("@finalUNC/Support/Closures/Debug")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.setstack">

local SlotOfFixture: number = 3

local Definition: Types.Definition = {
    Name = "debug.setstack",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "setstack" },
    Purpose = "Changes a local value of a function that runs now",
    Signature = "debug.setstack(Level: number, Index: number, Value: any): ()",
    Cases = {
        {
            Name = "changes a parameter",
            Level = "Core",
            Expect = "after debug.setstack(1, 1, Value), the first parameter has the new value",
            Fix = "Write to ci->base + index - 1. ci->func + index is wrong in a variadic function, because Luau moves its parameters",
            Run = function(Test: Test)
                local New: string = Values.RandomName()

                local function Frame(Token: string, Other: string, ...: any): string
                    Test.Target(1, 1, Other)

                    return Token
                end

                Test:Equal(Frame(Values.RandomName(), New, "extra"), New, "parameter 1 after the change")
            end,
        },
        {
            Name = "changes a function of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, a game function that calls this check has the new value in its local variable after that",
            Fix = "Write to the live registers of the CallInfo at the level, whoever compiled the function. Level 1 is the caller of debug.setstack, and level 2 is the game function here",
            Run = function(Test: Test)
                local Call: ExecutorTypes.Function, Read: any = Judge.Sealed(Test).Call, Env.Find("debug.getstack")

                Judge.CheckEffect(Test, "SetStack", function(Mark: string)
                    Call(function(): ()
                        local _, Slots: unknown = pcall(Read, 3)

                        Test.Target(2, Debug.Find(Slots, "Vault") or SlotOfFixture, Mark)
                    end)
                end)
            end,
        },
        {
            Name = "changes the caller at level 2",
            Level = "Core",
            Expect = "a helper function changes the first parameter of the function that called it",
            Fix = "Use L->ci - level. Level 0 is your C function, level 1 is its caller and level 2 is the next one",
            Run = function(Test: Test)
                local New: string = Values.RandomName()

                local function Poke(...: any): string
                    Test.Target(2, 1, New)

                    return "done"
                end

                local function Host(Token: string, ...: any): (string, string)
                    local Status = Poke()

                    return Token, Status
                end

                Test:Equal((Host(Values.RandomName())), New, "parameter 1 of the caller after the change")
            end,
        },
        {
            Name = "C function level raises an error",
            Level = "Core",
            Expect = "level 0 raises an error, and level 1 raises an error when pcall calls the function",
            Fix = "Check isLua(ci) before you write. A write to the frame of a C function damages the engine",
            Run = function(Test: Test)
                Test:Rejects("level 0", Test.Target, 0, 1, 0)
                Test:Rejects("level 1, which is pcall here", Test.Target, 1, 1, 0)
            end,
        },
        {
            Name = "changes a local variable",
            Level = "Strict",
            Expect = "a local table is replaced at the index that debug.getstack shows",
            Fix = "Use the same base and the same 1-based index as debug.getstack",
            Run = function(Test: Test)
                local Find, Read: ExecutorTypes.Function = Debug.Find, Test:Need("debug.getstack")

                local function Frame(Other: { unknown }, ...: any): (number?, { unknown })
                    local Box: { unknown } = {}
                    local _, Slots: unknown = pcall(Read, 2)
                    local Index: number? = Find(Slots, Box)

                    if Index then
                        Test.Target(1, Index, Other)
                    end

                    return Index, Box
                end

                local Other: { unknown } = {}
                local Index, Box = Frame(Other)

                if not Index then
                    Test:Skip("debug.getstack does not show the local table, so there is no index to use")
                end

                Test:Equal(Box, Other, "the local table after the change")
            end,
        },
        {
            Name = "keeps the other slots",
            Level = "Strict",
            Expect = "a change of slot 2 does not change parameters 1 and 3",
            Fix = "Write one TValue. Check that the index has exactly one offset of 1",
            Run = function(Test: Test)
                local One: string, Three: string, New: string =
                    Values.RandomName(), Values.RandomName(), Values.RandomName()

                local function Frame(First: string, Second: string, Third: string, ...: any): (string, string, string)
                    Test.Target(1, 2, New)

                    return First, Second, Third
                end

                Test:Same(
                    table.pack(Frame(One, Values.RandomName(), Three)),
                    table.pack(One, New, Three),
                    "the parameters"
                )
            end,
        },
        {
            Name = "closures see the new value",
            Level = "Strict",
            Expect = "a closure that shares the variable with the running function returns the new value",
            Fix = "Write into the live stack slot. An open UpVal points to this slot, so a copy of the frame is not enough",
            Run = function(Test: Test)
                local New: string = Values.RandomName()

                local function Outer(Value: string, ...: any): (string, string)
                    local function Read(...: any): string
                        return Value
                    end

                    Value = Value
                    Test.Target(1, 1, New)

                    return Read(), Value
                end

                Test:Equal((Outer(Values.RandomName())), New, "the value that the closure reads")
            end,
        },
        {
            Name = "returns nothing",
            Level = "Strict",
            Expect = "the call gives zero results",
            Fix = 'Return 0 from the C function. Code such as return "text", debug.setstack(1, 1, "new") adds each result to its own results',
            Run = function(Test: Test)
                local function Frame(Token: string, ...: any): (number, string)
                    local Count: number = select("#", Test.Target(1, 1, Token))

                    return Count, Token
                end

                Test:Equal((Frame(Values.RandomName())), 0, "the number of results")
            end,
        },
        {
            Name = "changes a suspended thread",
            Level = "Strict",
            Expect = "if the executor accepts a thread as first argument, the suspended function continues with the new value",
            Fix = "Write to the stack of the given thread, then call luaC_threadbarrier for that thread",
            Run = function(Test: Test)
                local Thread: thread = coroutine.create(function(Value: string, ...: any): string
                    coroutine.yield()

                    return Value
                end)

                local New: string = Values.RandomName()

                coroutine.resume(Thread, Values.RandomName())

                if not Test:Try(Test.Target, Thread, 1, 1, New) then
                    Test:Skip("this executor does not accept a thread here, which only some executors document")
                end

                local _, Value: unknown = coroutine.resume(Thread)

                Test:Equal(Value, New, "the parameter of the suspended function")
            end,
        },
        {
            Name = "index out of range raises an error",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "index 0 and an index past the frame each raise an error, and the frame stays the same",
            Fix = "Compare index - 1 with the size of the frame as unsigned numbers, and call luaL_argerror. A write past the frame damages the stack of another function",
            Run = function(Test: Test)
                local function Frame(Token: string, ...: any): string
                    for _, Index: number in { 0, 260 } do
                        Test:Rejects(`index {Index} of the frame`, function(...: any): ()
                            Test.Target(3, Index, Values.RandomName())
                        end)
                    end

                    return Token
                end

                local Old: string = Values.RandomName()

                Test:Equal(Frame(Old), Old, "parameter 1 after the calls")
            end,
        },
    },
}

return Definition
