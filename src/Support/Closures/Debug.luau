local Compile = require("@finalUNC/Support/Closures/Compile")
local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

local Debug = {}

type Function = ExecutorTypes.Function
type Table = ExecutorTypes.Table

export type Words = { [string]: any }

Debug.Mixed = [[
return function(Value, ...)
    local function Inner()
        return "$Inner"
    end

    return Value .. "$Text", Inner, {$Key = "$KeyText"}, math.abs(Value), Value * $Number,
        Value .. "$Start\0$End", Value .. ""
end
]]

local Templates = {
    Reply = [[
        return function(...)
            return "$Text"
        end
    ]],
    Words = [[
        return function(Value, ...)
            return Value .. "$First", Value .. "$Second", Value .. "$First", Value * $Number
        end
    ]],
    Nest = [[
        return function(Seed, ...)
            local function First(A, B, ...)
                return Seed, "$First"
            end

            local function Second(A)
                local function Deep(...)
                    return Seed, "$Deep"
                end

                return Deep
            end

            return First, Second
        end
    ]],
    Shell = [[
        return function(...)
            local function Ran(...)
                return "$Text"
            end

            return Ran
        end
    ]],
}

local Fixed: { [string]: { Function: Function, Words: Words } } = {
    Reply = {
        Function = function(...: any): string
            return "Kestrel"
        end,
        Words = {
            Text = "Kestrel",
        },
    },
    Words = {
        Function = function(Value: any, ...: any): (string, string, string, number)
            return Value .. "Osprey", Value .. "Merlin", Value .. "Osprey", Value * 98765.25
        end,
        Words = {
            First = "Osprey",
            Second = "Merlin",
            Number = 98765.25,
        },
    },
}

function Debug.Compile(Test: Types.Test, Source: string, ...: any): ...any
    return Compile.Need(Test, Source, `={Values.RandomName()}`)(...)
end

function Debug.Build(Test: Types.Test, Template: string): (Function, Words)
    local Words: Words = {}

    local Source: string = string.gsub(Template, "%$(%a+)", function(Name: string): string
        if not Words[Name] then
            Words[Name] = string.find(Name, "^Number") and Values.RandomNumber() + 0.25 or Values.RandomName()
        end

        return tostring(Words[Name])
    end)

    return Debug.Compile(Test, Source), Words
end

function Debug.New(Test: Types.Test, Name: "Reply" | "Words" | "Nest" | "Shell"): (Function, Words)
    local Known = Fixed[Name]

    if Known and not Compile.Try("return 1") then
        return Known.Function, Known.Words
    end

    return Debug.Build(Test, Templates[Name])
end

function Debug.Capture(Seed: any, ...: any): (Function, Function, Function, Table)
    local One: Table, Two: any, Three: any = {}, nil, Seed
    local Counter: any = Seed

    local function Read(...: any): (Table, any, any, any)
        return One, Two, Three, Counter
    end

    local function Bump(...: any): any
        Counter += 1

        return Counter
    end

    local function Peek(...: any): any
        return Counter
    end

    Two = Two

    return Read, Bump, Peek, One
end

function Debug.Find(List: unknown, Value: unknown): number?
    local Found: number? = nil

    if type(List) ~= "table" then
        return nil
    end

    for Key: unknown, v: unknown in next, List do
        if type(Key) == "number" and rawequal(v, Value) and (not Found or Key < Found) then
            Found = Key
        end
    end

    return Found
end

function Debug.NewSample(Seed: number): Function
    local function Sample(ReadStack: (() -> string)?, ...: any): (number, string)
        return Seed, ReadStack and ReadStack() or ""
    end

    return Sample
end

function Debug.NewTwin(Seed: number): Function
    local function Sample(ReadStack: (() -> string)?, ...: any): (number, string)
        return Seed, ReadStack and ReadStack() or ""
    end

    return Sample
end

function Debug.GameFunction(Test: Types.Test, Name: string): Function
    local Module = Lobby.NeedFixture(Test, "Shared", "Modules.Loaded", "a game function with known content")
    local Found: any = Env.Read(GameModules.Require(Module), Name)

    if type(Found) ~= "function" then
        Test:Skip("require does not load the modules of the game in this executor. See the result of require")
    end

    return Found
end

local function LoadCopy(Test: Types.Test, Module: ModuleScript): any
    local Require, Copy, Result: any = Witness.Game(Test).require, Module:Clone(), nil

    Copy.Name = Values.RandomName()
    Test:Defer(function(): ()
        Copy:Destroy()
    end)
    Witness.Run(Test, function(): ()
        Result = Require(Copy)
    end)

    return Result
end

function Debug.GameTwins(Test: Types.Test): (Function, Function, Function)
    if Lobby.Exists() then
        local Pages, Functions = Judge.Pages(Test), Judge.PageFunctions(Test)
        local Position: number = Values.RandomNumber(2, #Pages)

        return Functions[Position], LoadCopy(Test, Pages[Position]), Functions[Position - 1]
    end

    local Original, Class = Judge.NeedDefault(Test, "BaseOcclusion", "CameraModule", "GetOcclusionMode")
    local Module = GameModules.FindDefault("BaseOcclusion", "CameraModule")

    return Original, Module and Env.Read(LoadCopy(Test, Module), "GetOcclusionMode"), Class.new
end

function Debug.CheckImports(Test: Types.Test, ReadConstants: (Function) -> unknown): ()
    local Sample, Words = Debug.Build(Test, '--!optimize 1\nreturn function() return math.floor, "$Text" end')

    for Key: unknown, v: unknown in next, Test:Type(ReadConstants(Sample), "table", "the constants") do
        Test:OneOf(v, { "math", "floor", Words.Text }, `constant {tostring(Key)}`)
    end

    if not Lobby.Exists() then
        return
    end

    local Constants = ReadConstants(Debug.GameFunction(Test, "Count"))

    for Key: unknown, v: unknown in next, Test:Type(Constants, "table", "the constants of the game function") do
        Test:OneOf(
            type(v),
            { "number", "string", "boolean", "vector" },
            `the type of constant {tostring(Key)} of the game function`
        )
    end
end

function Debug.Shuffled(Test: Types.Test): (Function, { unknown })
    local Names: { string } = Values.Shuffle({ "A", "B", "C", "D" })
    local Contents: { [string]: unknown } = {
        A = {},
        B = Values.RandomNumber(),
        C = Values.RandomName(),
        D = function(): () end,
    }
    local Code: string = `local A, B, C, D = ... return function() return {table.concat(Names, ", ")} end`
    local Order: { unknown } = {}

    for Position: number, v: string in Names do
        Order[Position] = Contents[v]
    end

    return Debug.Compile(Test, Code, Contents.A, Contents.B, Contents.C, Contents.D), Order
end

function Debug.FlagReader(Test: Types.Test): ExecutorTypes.Of<"debug.getsafeenv">
    return Test:Has("debug.issafeenv") or Test:Need("debug.getsafeenv")
end

local function Absolute(Value: number): number
    return math.abs(Value)
end

function Debug.NewEnvironment(Test: Types.Test): (Function, Table, () -> boolean)
    local Code: string = "--!optimize 1\nreturn function(Value) return math.abs(Value) end"
    local Sample: Function = Absolute
    local Number: number = Values.RandomNumber()
    local Space: Table = {
        math = {
            abs = function(): string
                return "own"
            end,
        },
    }

    if Compile.Try("return 1") then
        Sample = Debug.Compile(Test, Code)
    end

    Test:Need("setfenv")(Sample, Space)

    return Sample,
        Space,
        function(): boolean
            return Sample(-Number) == Number and Space.math.abs(Number) == "own"
        end
end

return Debug
