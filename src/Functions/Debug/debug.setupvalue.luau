local Debug = require("@finalUNC/Support/Closures/Debug")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Memory = require("@finalUNC/Support/Closures/Memory")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.setupvalue">

local function CheckDefault(Test: Test): ()
    local New, Class = Judge.NeedDefault(Test, "BaseOcclusion", "CameraModule", "new")
    local Other: { unknown } = {}

    Test:Defer(function(): ()
        Test.Target(New, 1, Class)
    end)
    Test.Target(New, 1, Other)

    local Object: any = New()

    Test.Target(New, 1, Class)
    Test:Equal(
        getmetatable(Object),
        Other,
        "the metatable that the default function BaseOcclusion.new gives, which is its upvalue 1"
    )
end

local function CheckLobby(Test: Test): ()
    local Function = Judge.Sealed(Test).Upvalue

    Judge.CheckEffect(Test, "SetUpvalue", function(Mark: string): ()
        Test.Target(Function, 1, Mark)
    end, function(): ()
        Test.Target(Function, 1, "Vault")
    end)
end

local Definition: Types.Definition = {
    Name = "debug.setupvalue",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "setupvalue" },
    Purpose = "Replaces one captured variable of a Luau function",
    Signature = "debug.setupvalue(Target: (...any) -> ...any | number, Index: number, Value: any): ()",
    Cases = {
        {
            Name = "function reads the new value",
            Level = "Core",
            Expect = "after the captured number changes, the function returns the new number",
            Fix = "Write to uprefs[index - 1] of the closure. If the slot holds an UpVal, write through its v pointer",
            Run = function(Test: Test)
                local _, _, Peek = Debug.Capture(Values.RandomNumber())
                local New: number = Values.RandomNumber()

                Test.Target(Peek, 1, New)
                Test:Equal(Peek(), New, "the return value of the function")
            end,
        },
        {
            Name = "changes a function of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, a game script gets the new value when it calls its own function. In other games, the default function BaseOcclusion.new uses the new value",
            Fix = "Write to the upvalue of the closure that you receive. A copy of the closure with a new upvalue changes nothing for the game",
            Run = function(Test: Test)
                if Lobby.Exists() then
                    CheckLobby(Test)
                else
                    CheckDefault(Test)
                end
            end,
        },
        {
            Name = "shared variable stays shared",
            Level = "Core",
            Expect = "a second function that uses the same variable sees the new value, and both still share it after that",
            Fix = "Keep the UpVal in the slot and write through its v pointer. If you replace the UpVal, the two functions lose their link",
            Run = function(Test: Test)
                local _, Bump, Peek = Debug.Capture(Values.RandomNumber())
                local New: number = Values.RandomNumber()

                Test.Target(Peek, 1, New)
                Test:Equal(Bump(), New + 1, "the shared variable after the second function adds 1")
                Test:Equal(Peek(), New + 1, "the shared variable in the first function")
            end,
        },
        {
            Name = "C function raises an error",
            Level = "Core",
            Expect = "debug.setupvalue(math.abs, 1, 0) raises an error",
            Fix = "Check isC first and raise an error. The upvalues of a C closure can hold private objects of the engine",
            Run = function(Test: Test)
                Test:Rejects("math.abs as target", Test.Target, math.abs, 1, 0)
            end,
        },
        {
            Name = "running owner sees the new value",
            Level = "Strict",
            Expect = "the function that declared the variable reads the new value while it still runs",
            Fix = "An open UpVal points to the stack of the owner. Write through v, and do not close the UpVal before the write",
            Run = function(Test: Test)
                local New: number = Values.RandomNumber()

                local function Owner(Start: number, ...: any): (number, number)
                    local Count: number = Start

                    Count += 1

                    local function Read(...: any): number
                        return Count
                    end

                    Test.Target(Read, 1, New)

                    return Count, Read()
                end

                Test:Same(table.pack(Owner(1)), table.pack(New, New), "the variable in the owner and in the closure")
            end,
        },
        {
            Name = "copied variable changes in one closure only",
            Level = "Strict",
            Expect = "a second closure that captured the same constant variable keeps the old value",
            Fix = "Luau copies a variable that is never assigned again into each closure. Write only to the slot of the given closure",
            Run = function(Test: Test)
                local function Make(Seed: number, ...: any): (ExecutorTypes.Function, ExecutorTypes.Function)
                    local function First(...: any): number
                        return Seed
                    end

                    local function Second(...: any): number
                        return Seed
                    end

                    return First, Second
                end

                local Old: number, New: number = Values.RandomNumber(), Values.RandomNumber()
                local First, Second = Make(Old)

                Test.Target(First, 1, New)
                Test:Equal(First(), New, "the value in the changed closure")
                Test:Equal(Second(), Old, "the value in the other closure")
            end,
        },
        {
            Name = "keeps the other upvalues",
            Level = "Strict",
            Expect = "a change of upvalue 3 does not change upvalues 1, 2 and 4",
            Fix = "Check that the index has exactly one offset of 1",
            Run = function(Test: Test)
                local Old: number, New: number = Values.RandomNumber(), Values.RandomNumber()
                local Read, _, _, One = Debug.Capture(Old)

                Test.Target(Read, 3, New)
                Test:Same(table.pack(Read()), table.pack(One, nil, New, Old), "the captured values")
            end,
        },
        {
            Name = "replaces a captured function",
            Level = "Strict",
            Expect = "the function calls the new function after the change",
            Fix = "Copy the TValue of argument 3 for each type. Do not accept only numbers and strings",
            Run = function(Test: Test)
                local function Make(Action: ExecutorTypes.Function, ...: any): ExecutorTypes.Function
                    local function Call(...: any): unknown
                        return (Action())
                    end

                    return Call
                end

                local Old = Debug.New(Test, "Reply")
                local New, Words = Debug.New(Test, "Reply")
                local Call = Make(Old)

                Test.Target(Call, 1, New)
                Test:Equal(Call(), Words.Text, "the return value of the function")
            end,
        },
        {
            Name = "type change is clean",
            Level = "Strict",
            Expect = "a string or nil in place of a table is the new value, or raises an error and keeps the table",
            Fix = "Write the value and its type tag together. If you refuse other types, raise an error before you write",
            Run = function(Test: Test)
                local New: string = Values.RandomName()
                local Read, _, _, One = Debug.Capture(Values.RandomNumber())
                local Success: boolean = pcall(Test.Target, Read, 1, New)

                Test:Equal((Read()), Success and New or One, "captured value 1 after the change to a string")

                local Other, _, _, Two = Debug.Capture(Values.RandomNumber())

                Success = pcall(Test.Target, Other, 1, nil)
                Test:Equal((Other()), not Success and Two or nil, "captured value 1 after the change to nil")
            end,
        },
        {
            Name = "accepts a stack level",
            Level = "Strict",
            Expect = "level 1 changes an upvalue of the function that makes the call",
            Fix = "If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function",
            Run = function(Test: Test)
                local New: string = Values.RandomName()

                local function Make(Value: string, ...: any): ExecutorTypes.Function
                    local function Current(Write: typeof(Test.Target), Other: string, ...: any): string
                        Write(1, 1, Other)

                        return Value
                    end

                    return Current
                end

                Test:Equal(Make(Values.RandomName())(Test.Target, New), New, "upvalue 1 after the change")
            end,
        },
        {
            Name = "an impossible level raises an error",
            Level = "Strict",
            Expect = "the stack levels 0 and 2^31 raise an error",
            Fix = "Compare the number before you cast it to int, then call lua_getinfo and raise an error when it returns 0. Level 0 is debug.setupvalue itself, a C function",
            Run = function(Test: Test)
                for _, Level: number in { 0, 2 ^ 31 } do
                    Test:Rejects(`the stack level {Level}`, Test.Target, Level, 1, 1)
                end
            end,
        },
        {
            Name = "an impossible index raises an error",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "index 0 and 2^31 of a function without upvalues raise an error",
            Fix = "Compare the index with nupvalues as unsigned numbers before you write. Without this test the write lands in the object next to the closure",
            Run = function(Test: Test)
                local function Empty(): () end

                for _, Index: number in { 0, 2 ^ 31 } do
                    Test:Rejects(`index {Index} of a function without upvalues`, Test.Target, Empty, Index, 0)
                end
            end,
        },
        {
            Name = "index out of range raises an error",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "index 0 and the index after the last one each raise an error, and the captured values stay the same",
            Fix = "Compare the index with nupvalues before you write, and call luaL_argerror. A write after the array damages the next object in the heap, and lua_setupvalue only returns NULL",
            Run = function(Test: Test)
                local Number: number = Values.RandomNumber()
                local Read, _, _, One = Debug.Capture(Number)

                for _, Index: number in { 0, 5 } do
                    Test:Rejects(
                        `index {Index} of a function with 4 upvalues`,
                        Test.Target,
                        Read,
                        Index,
                        Values.RandomName()
                    )
                end

                Test:Same(table.pack(Read()), table.pack(One, nil, Number, Number), "the captured values")
            end,
        },
        {
            Name = "new value survives a garbage collection",
            Level = "Strict",
            OptIn = "Crash",
            Timeout = 60,
            Expect = "tables that only the upvalues hold are still correct after three collections",
            Fix = "After the write, call luaC_barrier(L, uv, value) if the slot holds an UpVal, or luaC_barrier(L, closure, value) if not. lua_setupvalue makes only the second call",
            Run = function(Test: Test)
                local Base: string, List: { ExecutorTypes.Function } = Values.RandomName(), {}

                for Position = 1, 400 do
                    local _, _, Peek = Debug.Capture(0)

                    List[Position] = Peek
                end

                local Turns: number = Memory.RepeatWhileCollecting(Test, function(Turn: number)
                    if List[Turn] then
                        Test.Target(List[Turn], 1, { `{Base}{Turn}` })
                    end
                end)

                for Position = 1, math.min(Turns, #List) do
                    Test:Same(List[Position](), { `{Base}{Position}` }, `the captured table of function {Position}`)
                end
            end,
        },
    },
}

return Definition
