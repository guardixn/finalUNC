local Debug = require("@finalUNC/Support/Closures/Debug")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.getupvalue">

local Definition: Types.Definition = {
    Name = "debug.getupvalue",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "getupvalue" },
    Purpose = "Returns one captured variable of a Luau function",
    Signature = "debug.getupvalue(Target: (...any) -> ...any | number, Index: number): any",
    Cases = {
        {
            Name = "reads the captured value at the index",
            Level = "Core",
            Expect = "indexes 1 to 4 give the captured table, number, text and function in the order in which the function uses them",
            Fix = "Read uprefs[index - 1] of the closure. The index starts at 1, and the first variable that the function uses has index 1",
            Run = function(Test: Test)
                local Sample, Order = Debug.Shuffled(Test)

                for Position: number, v: unknown in Order do
                    Test:Equal(Test.Target(Sample, Position), v, `upvalue {Position}`)
                end
            end,
        },
        {
            Name = "reads a function of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, upvalue 1 of a game function is the number that the server knows. In other games, upvalue 1 of the default function BaseOcclusion.new is the table BaseOcclusion",
            Fix = "Read the uprefs of closures that Roblox loaded in the same way as those of the executor. If only this check fails, the offsets of your own closures are different, for example because of another compiler option",
            Run = function(Test: Test)
                if Lobby.Exists() then
                    Judge.CheckAnswer(Test, "Number", Test.Target(Judge.Sealed(Test).Upvalues, 1), "upvalue 1")
                    return
                end

                local New, Class = Judge.NeedDefault(Test, "BaseOcclusion", "CameraModule", "new")

                Test:Equal(
                    Test.Target(New, 1),
                    Class,
                    "upvalue 1 of the default function BaseOcclusion.new, which is its class"
                )
            end,
        },
        {
            Name = "gives the current value",
            Level = "Core",
            Expect = "after another function adds 1 to the shared variable, the result is also higher by 1",
            Fix = "If the slot holds an UpVal, read the value through its v pointer. Read it at each call and do not keep a copy",
            Run = function(Test: Test)
                local Number: number = Values.RandomNumber()
                local _, Bump, Peek = Debug.Capture(Number)

                Test:Equal(Test.Target(Peek, 1), Number, "the shared variable before the change")
                Bump()
                Test:Equal(Test.Target(Peek, 1), Number + 1, "the shared variable after the change")
            end,
        },
        {
            Name = "index out of range raises an error",
            Level = "Core",
            Expect = "index 5 of a function with 4 upvalues, index 0, and index 1 of a function without upvalues raise an error",
            Fix = "Compare the index with nupvalues of the closure and raise an error. lua_getupvalue returns NULL in this case",
            Run = function(Test: Test)
                local Read = Debug.Capture(Values.RandomNumber())

                Test:Rejects("index 5 of 4", Test.Target, Read, 5)
                Test:Rejects("index 0", Test.Target, Read, 0)
                Test:Rejects("index 1 of 0", Test.Target, (Debug.New(Test, "Reply")), 1)
            end,
        },
        {
            Name = "C function raises an error",
            Level = "Core",
            Expect = "debug.getupvalue(math.abs, 1) raises an error",
            Fix = "Check isC first and raise an error. lua_getupvalue accepts C closures, but their upvalues can hold private objects of the engine",
            Run = function(Test: Test)
                Test:Rejects("math.abs as target", Test.Target, math.abs, 1)
            end,
        },
        {
            Name = "C function with upvalues is refused or read",
            Level = "Strict",
            Expect = "index 1 of a coroutine.wrap function raises an error (sUNC) or gives the thread that this C closure holds",
            Fix = "Check isC before the range check and raise an error. If you accept C closures, read upvals of the C part of the Closure, because uprefs belongs to Luau closures",
            Run = function(Test: Test)
                local Wrapped = coroutine.wrap(function(...: any): () end)
                local Success: boolean, Value: unknown = pcall(Test.Target, Wrapped, 1)

                Test:OneOf(
                    Success and type(Value) or "error",
                    { "error", "thread" },
                    "the type of the result, or error if the call was refused"
                )

                if Success then
                    Test:Note("this executor reads the upvalues of C functions. sUNC says that they raise an error")
                end
            end,
        },
        {
            Name = "reads a variable while its owner runs",
            Level = "Strict",
            Expect = "a variable that still lives on the stack of the function that declared it gives its value, and not nil",
            Fix = "An open UpVal has its value on the stack of the owner. Read through the v pointer in both states, and do not read u.value",
            Run = function(Test: Test)
                local function Owner(Read: typeof(Test.Target), Start: number, ...: any): (unknown, number)
                    local Count: number = Start

                    Count += 1

                    local function Inner(...: any): number
                        return Count
                    end

                    local Value = Read(Inner, 1)

                    return Value, Inner()
                end

                local Value, Count = Owner(Test.Target, Values.RandomNumber())

                Test:Equal(Value, Count, "upvalue 1 of a function whose owner still runs")
            end,
        },
        {
            Name = "nil upvalue gives nil",
            Level = "Strict",
            Expect = "an upvalue that exists and is nil gives nil without an error",
            Fix = "Test the name pointer that lua_getupvalue returns, or the index. Do not raise an error because the value is nil",
            Run = function(Test: Test)
                local Read = Debug.Capture(Values.RandomNumber())

                Test:Equal(Test:Runs("index 2, which is nil", Test.Target, Read, 2), nil, "upvalue 2")
            end,
        },
        {
            Name = "returns only the value",
            Level = "Strict",
            Expect = "the call gives exactly one result",
            Fix = "Do not return the name of lua_getupvalue before the value. The name is empty in Roblox",
            Run = function(Test: Test)
                local Read = Debug.Capture(Values.RandomNumber())

                Test:Equal(select("#", Test.Target(Read, 3)), 1, "the number of results")
            end,
        },
        {
            Name = "accepts a stack level",
            Level = "Strict",
            Expect = "level 1 reads an upvalue of the function that makes the call",
            Fix = "If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function",
            Run = function(Test: Test)
                local Box: { unknown } = {}

                local function Current(Read: typeof(Test.Target), ...: any): (unknown, { unknown })
                    local Value = Read(1, 1)

                    return Value, Box
                end

                Test:Equal((Current(Test.Target)), Box, "upvalue 1 at level 1")
            end,
        },
    },
}

return Definition
