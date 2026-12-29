local Compile = require("@finalUNC/Support/Compile")
local Env = require("@finalUNC/Core/Env")
local GameModules = require("@finalUNC/Support/GameModules")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Debug = {}

Debug.Mixed = [[
return function(Value, ...)
    local function Inner()
        return "$Inner"
    end

    return Value .. "$Text", Inner, {$Key = "$KeyText"}, math.abs(Value), Value * $Number,
        Value .. "$Start\0$End", Value .. ""
end
]]

local Templates: { [string]: string } = {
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
    Traced = [[
        return function(Seed, ...)
            local function Sample(...)
                return Seed, debug.traceback()
            end

            return Sample
        end
    ]],
}

local Fixed: { [string]: any } = {
    Reply = {
        Function = function(...: any): string
            return "Kestrel"
        end,
        Words = {
            Text = "Kestrel",
        },
    },
    Words = {
        Function = function(Value: any, ...: any): (any, any, any, any)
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

function Debug.Build(Test: Types.Test, Template: string): (any, { [string]: any })
    local Words: { [string]: any } = {}

    local Source: string = string.gsub(Template, "%$(%a+)", function(Name: string): string
        if not Words[Name] then
            Words[Name] = string.find(Name, "^Number") and Values.RandomNumber() + 0.25 or Values.RandomName()
        end

        return tostring(Words[Name])
    end)

    return Debug.Compile(Test, Source), Words
end

function Debug.New(Test: Types.Test, Name: string): (any, { [string]: any })
    if Fixed[Name] and not Compile.Try("return 1") then
        return Fixed[Name].Function, Fixed[Name].Words
    end

    return Debug.Build(Test, Templates[Name])
end

function Debug.Capture(Seed: any, ...: any): (any, any, any, any)
    local One: any, Two: any, Three: any = {}, nil, Seed
    local Counter: any = Seed

    local function Read(...: any): (any, any, any, any)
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

function Debug.Find(List: any, Value: any): number?
    local Found: number? = nil

    if type(List) ~= "table" then
        return nil
    end

    for Key: any, v: any in next, List do
        if type(Key) == "number" and rawequal(v, Value) and (not Found or Key < Found) then
            Found = Key
        end
    end

    return Found
end

function Debug.NewPair(Test: Types.Test): (any, any)
    local Factory = Debug.New(Test, "Traced")

    return Factory(1), Factory(2)
end

function Debug.GameFunction(Test: Types.Test, Name: string): any
    local Module = Lobby.NeedFixture(Test, "Shared", "Modules.Loaded", "a game function with known content")
    local Function: any = Env.Read(GameModules.Require(Module), Name)

    if type(Function) ~= "function" then
        Test:Skip("require does not load the modules of the game in this executor. See the result of require")
    end

    return Function
end

function Debug.CheckImports(Test: Types.Test, ReadConstants: (any) -> any): ()
    local Sample, Words = Debug.Build(Test, '--!optimize 1\nreturn function() return math.floor, "$Text" end')

    for Key: any, v: any in next, Test:Type(ReadConstants(Sample), "table", "the constants") do
        Test:OneOf(v, { "math", "floor", Words.Text }, `constant {tostring(Key)}`)
    end

    if not Lobby.Exists() then
        return
    end

    for Key: any, v: any in next, ReadConstants(Debug.GameFunction(Test, "Count")) do
        Test:OneOf(
            type(v),
            { "number", "string", "boolean", "vector" },
            `the type of constant {tostring(Key)} of the game function`
        )
    end
end

function Debug.Shuffled(Test: Types.Test): (any, { any })
    local Names: { string } = Values.Shuffle({ "A", "B", "C", "D" })
    local Contents: { [string]: any } = {
        A = {},
        B = Values.RandomNumber(),
        C = Values.RandomName(),
        D = function(): () end,
    }
    local Code: string = `local A, B, C, D = ... return function() return {table.concat(Names, ", ")} end`
    local Order: { any } = {}

    for Position: number, v: string in Names do
        Order[Position] = Contents[v]
    end

    return Debug.Compile(Test, Code, Contents.A, Contents.B, Contents.C, Contents.D), Order
end

function Debug.FlagReader(Test: Types.Test): (...any) -> ...any
    return Test:Has("debug.issafeenv") or Test:Need("debug.getsafeenv")
end

local function Absolute(Value: number): number
    return math.abs(Value)
end

function Debug.NewEnvironment(Test: Types.Test): (any, { [any]: any }, () -> boolean)
    local Code: string = "--!optimize 1\nreturn function(Value) return math.abs(Value) end"
    local Sample = Compile.Try("return 1") and Debug.Compile(Test, Code) or Absolute
    local Number: number = Values.RandomNumber()
    local Space: { [any]: any } = {
        math = {
            abs = function(): string
                return "own"
            end,
        },
    }

    Test:Need("setfenv")(Sample, Space)

    return Sample,
        Space,
        function(): boolean
            return Sample(-Number) == Number and Space.math.abs(Number) == "own"
        end
end

return Debug
