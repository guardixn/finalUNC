local Debug = require("@finalUNC/Support/Closures/Debug")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"debug.getconstants">

local Definition: Types.Definition = {
    Name = "debug.getconstants",
    Category = "Debug",
    Tier = "Standard",
    Aliases = { "getconstants" },
    Purpose = "Returns the constants of a Luau function by index",
    Signature = "debug.getconstants(Target: (...any) -> ...any | number): {[number]: any}",
    Cases = {
        {
            Name = "returns every constant at its index",
            Level = "Core",
            Expect = "a function with two strings and one number gives exactly these three values at indexes 1, 2 and 3",
            Fix = "Copy k[0] to k[sizek - 1] of the Proto to the indexes 1 to sizek",
            Run = function(Test: Test)
                local Sample, Words = Debug.New(Test, "Words")

                Test:Same(Test.Target(Sample), { Words.First, Words.Second, Words.Number }, "the constants")
            end,
        },
        {
            Name = "reads the text of a game function",
            Level = "Core",
            Expect = "in the finalUNC lobby, the constants of ten game functions give the ten words that the server put there. In other games, a default function of Roblox gives its text",
            Fix = "Decode the k array of a Proto that Roblox loaded. If your own scripts work and this check fails, the executor loads its scripts with another encoding or leaves lazy protos of the game unbuilt",
            Run = function(Test: Test)
                Judge.CheckGameText(Test, Test.Target)
            end,
        },
        {
            Name = "C function raises an error",
            Level = "Core",
            Expect = "debug.getconstants(math.abs) raises an error",
            Fix = "Check isC first and raise an error. A C closure has no Proto, so l.p is a wrong pointer",
            Run = function(Test: Test)
                Test:Rejects("math.abs as target", Test.Target, math.abs)
            end,
        },
        {
            Name = "hidden constants do not stop the list",
            Level = "Strict",
            Expect = "the strings and numbers after a closure, a table template and an import are in the list, at each optimization level",
            Fix = "Continue after a constant that you cannot show. Do not stop at the first nil",
            Run = function(Test: Test)
                for Optimization = 0, 2 do
                    local Sample, Words = Debug.Build(Test, `--!optimize {Optimization}\n{Debug.Mixed}`)
                    local List = Test.Target(Sample)

                    for _, v: unknown in { Words.Text, Words.Key, Words.KeyText, "math", "abs", Words.Number, "" } do
                        Test:Contains(List, v, `the constants at optimization level {Optimization}`)
                    end
                end
            end,
        },
        {
            Name = "indexes match debug.getconstant",
            Level = "Strict",
            Expect = "entry i is the same value as debug.getconstant(Function, i), also after a hidden constant",
            Fix = "Use lua_rawseti(L, -2, i + 1) with the real index. A list made with table.insert moves the later entries down",
            Run = function(Test: Test)
                local Read = Test:Need("debug.getconstant")
                local Sample = Debug.Build(Test, `--!optimize 1\n{Debug.Mixed}`)
                local List = Test.Target(Sample)

                for Position = 1, Test:Contains(List, "", "the constants") do
                    Test:Equal(List[Position], Read(Sample, Position), `entry {Position}`)
                end
            end,
        },
        {
            Name = "keeps zero bytes",
            Level = "Strict",
            Expect = "a constant with a zero byte in the middle has its full length",
            Fix = "Push the TValue itself, or use lua_pushlstring with ts->len. lua_pushstring stops at the first zero byte",
            Run = function(Test: Test)
                local Sample, Words = Debug.Build(Test, Debug.Mixed)

                Test:Contains(Test.Target(Sample), `{Words.Start}\0{Words.End}`, "the constants")
            end,
        },
        {
            Name = "hides closures and templates",
            Level = "Strict",
            Expect = "each value is a number, a string, a boolean or a vector",
            Fix = "Leave a hole for function and table constants. A script could run a closure that the loader made, or change a table template",
            Run = function(Test: Test)
                local Sample = Debug.Build(Test, `--!optimize 1\n{Debug.Mixed}`)
                local List = Test:Type(Test.Target(Sample), "table", "the return value")

                for Key: unknown, v: unknown in next, List do
                    Test:OneOf(
                        type(v),
                        { "number", "string", "boolean", "vector" },
                        `the type of entry {tostring(Key)}`
                    )
                end
            end,
        },
        {
            Name = "hides imports",
            Level = "Strict",
            Expect = "a function that uses math.floor and one text has only the strings math, floor and the text, and a function of the game has no function in the list",
            Fix = "Leave a hole for each import. Its slot in k holds the packed ids of the names before Luau resolves it, and the function after that. Find these slots through the GETIMPORT instructions, because a packed id looks like a number",
            Run = function(Test: Test)
                Debug.CheckImports(Test, Test.Target)
            end,
        },
        {
            Name = "shows a boolean constant",
            Level = "Strict",
            Expect = "a function that returns Value or true has the constant true",
            Fix = "Add LUA_TBOOLEAN to the types that you push. Luau keeps true in k when an instruction such as ORK uses it",
            Run = function(Test: Test)
                local Body: string = "return function(Value, ...) return Value or true end"
                local Sample = Debug.Compile(Test, `--!optimize 1\n{Body}`)

                Test:Contains(Test.Target(Sample), true, "the constants")
            end,
        },
        {
            Name = "function without constants gives an empty table",
            Level = "Strict",
            Expect = "a function that only returns a captured variable has no constants",
            Fix = "Return a new empty table when sizek is 0. Do not return nil and do not add upvalues to the list",
            Run = function(Test: Test)
                local _, _, Peek = Debug.Capture(Values.RandomNumber())

                Test:Same(Test.Target(Peek), {}, "the constants")
            end,
        },
        {
            Name = "accepts a stack level",
            Level = "Strict",
            Expect = "level 1 gives the constants of the function that makes the call",
            Fix = "If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function",
            Run = function(Test: Test)
                local Sample, Words = Debug.Build(Test, [[return function(Read) return (Read(1)), "$Text" end]])

                Test:Contains((Sample(Test.Target)), Words.Text, "the constants at level 1")
            end,
        },
        {
            Name = "handles a large function",
            Level = "Strict",
            Expect = "a function with 1000 different strings gives each of them one time",
            Fix = "Use sizek as the limit. Do not use a fixed buffer, and do not cut the list at 255 entries",
            Run = function(Test: Test)
                local Base: string, Lines: { string } = Values.RandomName(), {}

                for Position = 1, 1000 do
                    Lines[Position] = `Last = Value .. "{Base}{Position}"`
                end

                local Body: string = table.concat(Lines, "\n")
                local Sample = Debug.Compile(Test, `return function(Value, ...) local Last {Body} return Last end`)
                local List = Test:Type(Test.Target(Sample), "table", "the return value")
                local Seen: { [unknown]: number }, Total: number = {}, 0

                for _, v: unknown in next, List do
                    Seen[v] = (Seen[v] or 0) + 1
                    Total += 1
                end

                Test:Equal(Total, 1000, "the number of constants")

                for Position = 1, 1000 do
                    Test:Equal(Seen[`{Base}{Position}`], 1, `the count of the string {Base}{Position}`)
                end
            end,
        },
        {
            Name = "an impossible level raises an error",
            Level = "Strict",
            Expect = "the stack levels 0, 1000 and 2^48 each raise an error",
            Fix = "Compare the number before you cast it to int, then call lua_getinfo and raise an error when it returns 0. Level 0 is debug.getconstants itself, a C function",
            Run = function(Test: Test)
                for _, Level: number in { 0, 1000, 2 ^ 48 } do
                    Test:Rejects(`the stack level {Level}`, Test.Target, Level)
                end
            end,
        },
        {
            Name = "bad target gives no result",
            Level = "Strict",
            Expect = "nil and a table as target each give an error or nil",
            Fix = "Check the type of argument 1 before you read a closure from it. Accept a function or a number, and call luaL_typeerror for other types",
            Run = function(Test: Test)
                Test:GivesNone("nil as target", Test.Target, nil)
                Test:GivesNone("a table as target", Test.Target, {})
            end,
        },
    },
}

return Definition
