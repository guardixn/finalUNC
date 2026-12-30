local Debug = require("@finalUNC/Support/Closures/Debug")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.getupvalues">

local Definition: Types.Definition = {
    Name = "debug.getupvalues",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "getupvalues" },
    Purpose = "Returns all captured variables of a Luau function by index",
    Signature = "debug.getupvalues(Target: (...any) -> ...any | number): {[number]: any}",
    Cases = {
        {
            Name = "returns every captured value",
            Level = "Core",
            Expect = "keys 1 to 4 are the captured table, number, text and function in the order in which the function uses them",
            Fix = "Copy uprefs[0] to uprefs[nupvalues - 1] to the keys 1 to nupvalues. If a slot holds an UpVal, read through its v pointer",
            Run = function(Test: Test)
                local Sample, Order = Debug.Shuffled(Test)

                Test:Same(Test.Target(Sample), Order, "the upvalues")
            end,
        },
        {
            Name = "reads a function of the game",
            Level = "Core",
            Expect = "in the finalUNC lobby, the two upvalues of a game function are the number and the text that the server knows. In other games, the default function BaseOcclusion.new gives only the table BaseOcclusion",
            Fix = "Read the uprefs of closures that Roblox loaded in the same way as those of the executor. The count is nupvalues of the closure",
            Run = function(Test: Test)
                if not Lobby.Exists() then
                    local New, Class = Judge.NeedDefault(Test, "BaseOcclusion", "CameraModule", "new")

                    Test:Same(Test.Target(New), { Class }, "the upvalues of the default function BaseOcclusion.new")
                    return
                end

                local List = Test:Type(Test.Target(Judge.Sealed(Test).Upvalues), "table", "the return value")

                Judge.CheckAnswer(Test, "Number", List[1], "entry 1")
                Judge.CheckAnswer(Test, "Upvalue", List[2], "entry 2")
            end,
        },
        {
            Name = "function without upvalues gives an empty table",
            Level = "Core",
            Expect = "the table has no entries",
            Fix = "Return a new empty table when nupvalues is 0. Do not return nil",
            Run = function(Test: Test)
                Test:Same(Test.Target((Debug.New(Test, "Reply"))), {}, "the upvalues")
            end,
        },
        {
            Name = "gives the current value",
            Level = "Core",
            Expect = "after another function adds 1 to the shared variable, entry 1 is also higher by 1",
            Fix = "Read the UpVal at each call. Do not keep a copy from the time when the closure was made",
            Run = function(Test: Test)
                local Number: number = Values.RandomNumber()
                local _, Bump, Peek = Debug.Capture(Number)

                Bump()
                Test:Same(Test.Target(Peek), { Number + 1 }, "the upvalues")
            end,
        },
        {
            Name = "C function gives no values",
            Level = "Strict",
            Expect = "debug.getupvalues(math.abs) raises an error (sUNC) or gives an empty table",
            Fix = "Check isC first and raise an error. The upvalues of a C closure can hold private objects of the engine",
            Run = function(Test: Test)
                local Success: boolean, List: any = Test:Try(Test.Target, math.abs)

                Test:True(
                    not Success or type(List) == "table" and next(List) == nil,
                    "math.abs gives an error or an empty table"
                )

                if Success then
                    Test:Note("this executor accepts C functions. sUNC says that they raise an error")
                end
            end,
        },
        {
            Name = "reads a variable while its owner runs",
            Level = "Strict",
            Expect = "a variable that still lives on the stack of the function that declared it is in the list",
            Fix = "An open UpVal has its value on the stack of the owner. Read through the v pointer in both states, and do not read u.value",
            Run = function(Test: Test)
                local function Owner(Read: typeof(Test.Target), Start: number, ...: any): (unknown, number)
                    local Count: number = Start

                    Count += 1

                    local function Inner(...: any): number
                        return Count
                    end

                    local Value = Read(Inner)[1]

                    return Value, Inner()
                end

                local Value, Count = Owner(Test.Target, Values.RandomNumber())

                Test:Equal(Value, Count, "entry 1 for a function whose owner still runs")
            end,
        },
        {
            Name = "nil upvalue leaves a hole",
            Level = "Strict",
            Expect = "key 2 is empty and the values after it keep their index",
            Fix = "Use lua_rawseti with the real index. A list made with table.insert moves the later entries down",
            Run = function(Test: Test)
                local Seed: string = Values.RandomName()
                local Read, _, _, One = Debug.Capture(Seed)

                Test:Same(Test.Target(Read), {
                    [1] = One,
                    [3] = Seed,
                    [4] = Seed,
                }, "the upvalues")
            end,
        },
        {
            Name = "indexes match debug.getupvalue",
            Level = "Strict",
            Expect = "entry i is the same value as debug.getupvalue(Function, i)",
            Fix = "Use the same order and the same 1-based index in both functions",
            Run = function(Test: Test)
                local Single = Test:Need("debug.getupvalue")
                local Read = Debug.Capture(Values.RandomNumber())
                local List = Test:Type(Test.Target(Read), "table", "the return value")

                for Position = 1, 4 do
                    Test:Equal(List[Position], Single(Read, Position), `entry {Position}`)
                end
            end,
        },
        {
            Name = "handles many upvalues",
            Level = "Strict",
            Expect = "a function that captures 100 tables gives all of them in order",
            Fix = "Use nupvalues as the limit, and make space on the stack with lua_checkstack if you push more than one value",
            Run = function(Test: Test)
                local Names: { string }, Captured: { { number } } = {}, {}

                for Position = 1, 100 do
                    Names[Position], Captured[Position] = `V{Position}`, { Position }
                end

                local Joined: string = table.concat(Names, ", ")
                local Code: string = `local {Joined} = ... return function(...) return {Joined} end`
                local Sample = Debug.Compile(Test, Code, table.unpack(Captured))
                local List = Test:Type(Test.Target(Sample), "table", "the return value")

                for Position = 1, 100 do
                    Test:Equal(List[Position], Captured[Position], `entry {Position}`)
                end
            end,
        },
        {
            Name = "accepts a stack level",
            Level = "Strict",
            Expect = "level 1 gives the upvalues of the function that makes the call",
            Fix = "If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function",
            Run = function(Test: Test)
                local Box: { unknown } = {}

                local function Current(...: any): ({ [number]: unknown }, { unknown })
                    local List = Test.Target(1)

                    return List, Box
                end

                Test:Contains((Current()), Box, "the upvalues at level 1")
            end,
        },
    },
}

return Definition
