local Debug = require("@finalUNC/Support/Closures/Debug")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"debug.getconstant">

local function Lister(Test: Test): (ExecutorTypes.Function) -> { unknown }
    return function(Target: ExecutorTypes.Function): { unknown }
        local List: { unknown } = {}

        for Position = 1, 8 do
            local Success: boolean, Value: unknown = pcall(Test.Target, Target, Position)

            List[Position] = Success and Value or nil
        end

        return List
    end
end

local Definition: Types.Definition = {
    Name = "debug.getconstant",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "getconstant" },
    Purpose = "Returns one constant of a Luau function",
    Signature = "debug.getconstant(Target: (...any) -> ...any | number, Index: number): any",
    Cases = {
        {
            Name = "reads the constant at the index",
            Level = "Core",
            Expect = "indexes 1, 2 and 3 give the first string, the second string and the number",
            Fix = "Read k[index - 1] of the Proto. The index starts at 1",
            Run = function(Test: Test)
                local Sample, Words = Debug.New(Test, "Words")

                Test:Equal(Test.Target(Sample, 1), Words.First, "constant 1")
                Test:Equal(Test.Target(Sample, 2), Words.Second, "constant 2")
                Test:Equal(Test.Target(Sample, 3), Words.Number, "constant 3")
            end,
        },
        {
            Name = "reads the text of a game function",
            Level = "Core",
            Expect = "in the finalUNC lobby, the constants of ten game functions give the ten words that the server put there. In other games, a default function of Roblox gives its text",
            Fix = "Decode the k array of a Proto that Roblox loaded. If your own scripts work and this check fails, the executor loads its scripts with another encoding or leaves lazy protos of the game unbuilt",
            Run = function(Test: Test)
                Judge.CheckGameText(Test, Lister(Test))
            end,
        },
        {
            Name = "C function raises an error",
            Level = "Core",
            Expect = "debug.getconstant(math.abs, 1) raises an error",
            Fix = "Check isC first and raise an error. A C closure has no Proto, so l.p is a wrong pointer",
            Run = function(Test: Test)
                Test:Rejects("math.abs as target", Test.Target, math.abs, 1)
            end,
        },
        {
            Name = "an impossible index or level raises an error",
            Level = "Strict",
            Expect = "index 0 and 2^56, and the stack levels 0 and 2^60, each raise an error",
            Fix = "Read the number with luaL_checknumber and compare it before you cast it. 2^56 becomes 0 as an int, and then a test for a large index lets it through. Level 0 is debug.getconstant itself, a C function",
            Run = function(Test: Test)
                local Sample = Debug.New(Test, "Words")

                for _, Index: number in { 0, 2 ^ 56 } do
                    Test:Rejects(`index {Index} of a function with constants`, Test.Target, Sample, Index)
                end

                for _, Level: number in { 0, 2 ^ 60 } do
                    Test:Rejects(`the stack level {Level}`, Test.Target, Level, 1)
                end
            end,
        },
        {
            Name = "index out of range gives no value",
            Level = "Strict",
            Expect = "the index after the last one and index 0 each give nil (sUNC) or an error (UNC)",
            Fix = "Subtract 1 and compare with sizek as unsigned numbers. This stops 0, negative and large indexes with one test",
            Run = function(Test: Test)
                local Sample = Debug.New(Test, "Words")

                for _, Index: number in { 4, 0 } do
                    Test:GivesNone(`index {Index} of a function with 3 constants`, Test.Target, Sample, Index)
                end
            end,
        },
        {
            Name = "hidden constant gives nil",
            Level = "Strict",
            Expect = "each slot up to the last constant can be read, and a closure, an import or a table template gives nil",
            Fix = "Push nil for each constant that is not a number, string, boolean or nil. The slot exists, so an error is wrong",
            Run = function(Test: Test)
                local Sample = Debug.Build(Test, `--!optimize 1\n{Debug.Mixed}`)

                for Position = 1, 20 do
                    local Value = Test:Runs(`constant {Position}`, Test.Target, Sample, Position)

                    Test:OneOf(type(Value), { "nil", "number", "string", "boolean" }, `the type of constant {Position}`)

                    if Value == "" then
                        return
                    end
                end

                Test:Fail("the last constant of the function", "an empty string", "no empty string at indexes 1 to 20")
            end,
        },
        {
            Name = "hides imports",
            Level = "Strict",
            Expect = "a function that uses math.floor and one text gives only the strings math, floor and the text, and a function of the game gives no function",
            Fix = "Push nil for an import. luau_load stores the value that the import has at load time in its slot of k, so check the type of each constant before you show it. Never show the packed id from the GETIMPORT instruction, because it looks like a number",
            Run = function(Test: Test)
                Debug.CheckImports(Test, Lister(Test))
            end,
        },
        {
            Name = "hidden constants keep their index",
            Level = "Strict",
            Expect = "the strings after a closure constant are at the same index as in the compiled function",
            Fix = "Index the k array directly. Do not index a list from which you removed the hidden constants",
            Run = function(Test: Test)
                local Constants = Test:Need("debug.getconstants")
                local Sample, Words = Debug.Build(Test, `--!optimize 1\n{Debug.Mixed}`)

                for _, v: string in { Words.Text, Words.KeyText, "abs" } do
                    local Index: number = Debug.Find(Constants(Sample), v)
                        or Test:Skip(`debug.getconstants does not list "{v}", so there is no index to compare`)

                    Test:Equal(Test.Target(Sample, Index), v, `constant {Index}`)
                end
            end,
        },
        {
            Name = "keeps zero bytes",
            Level = "Strict",
            Expect = "a constant with a zero byte in the middle has its full length",
            Fix = "Push the TValue itself, or use lua_pushlstring with ts->len. lua_pushstring stops at the first zero byte",
            Run = function(Test: Test)
                local Sample, Words = Debug.Build(Test, [[return function(...) return "$Start\0$End" end]])

                Test:Equal(Test.Target(Sample, 1), `{Words.Start}\0{Words.End}`, "constant 1")
            end,
        },
        {
            Name = "accepts a stack level",
            Level = "Strict",
            Expect = "level 1 reads the constants of the function that makes the call",
            Fix = "If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function",
            Run = function(Test: Test)
                local Sample, Words =
                    Debug.Build(Test, [[return function(Read, Position) return (Read(1, Position)), "$Text" end]])

                local List: { unknown } = {}

                for Position = 1, 5 do
                    local Success: boolean, Value: unknown = pcall(Sample, Test.Target, Position)

                    List[Position] = Success and Value or nil
                end

                Test:Contains(List, Words.Text, "the constants 1 to 5 at level 1")
            end,
        },
        {
            Name = "bad target gives no result",
            Level = "Strict",
            Expect = "nil and a table as target each give an error or nil",
            Fix = "Check the type of argument 1 before you read a closure from it. Accept a function or a number, and call luaL_typeerror for other types",
            Run = function(Test: Test)
                Test:GivesNone("nil as target", Test.Target, nil, 1)
                Test:GivesNone("a table as target", Test.Target, {}, 1)
            end,
        },
    },
}

return Definition
