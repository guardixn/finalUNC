local Closures = require("@finalUNC/Support/Closures/Closures")
local Debug = require("@finalUNC/Support/Closures/Debug")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getfunctionhash">

local Definition: Types.Definition = {
    Name = "getfunctionhash",
    Category = "Closures",
    Tier = "Standard",
    Aliases = { "get_function_hash" },
    Purpose = "Returns a SHA-384 hash of the instructions and the constants of a Luau function, as hex text",
    Signature = "getfunctionhash(Target: (...any) -> ...any): string",
    Cases = {
        {
            Name = "returns 96 hex characters",
            Level = "Core",
            Expect = "the hash is a string of 96 characters from 0-9 and a-f",
            Fix = "SHA-384 gives 48 bytes, which is 96 hex characters. 64 characters mean SHA-256, and 48 characters mean that you returned the raw bytes",
            Run = function(Test: Test)
                local Hash = Test:Type(
                    Test.Target(function(): number
                        return 1
                    end),
                    "string",
                    "the hash"
                )

                Test:Equal(#Hash, 96, "the length of the hash")
                Test:True(string.match(Hash, "^%x+$") ~= nil, "the hash has only hex characters")
            end,
        },
        {
            Name = "same code gives the same hash",
            Level = "Core",
            Expect = "two functions with the same code on different lines have the same hash",
            Fix = "Hash the data in Closure.l.p. The address of the closure, the debug name, the source and the lines must not be in it",
            Run = function(Test: Test)
                local function First(): (string, number)
                    return "Same", 1
                end

                local function Second(): (string, number)
                    return "Same", 1
                end

                Test:Equal(Test.Target(First), Test.Target(First), "the second hash of one function")
                Test:Equal(Test.Target(Second), Test.Target(First), "the hash of another function with the same code")
            end,
        },
        {
            Name = "reads the function without a call",
            Level = "Core",
            Expect = "two functions that store another number and return nothing have different hashes, and neither of them runs",
            Fix = "Hash the arrays code and k of the Proto. Never call the function to find out what it does",
            Run = function(Test: Test)
                local Stored: number = 0

                local function StoreOne(): ()
                    Stored = 1
                end

                local function StoreTwo(): ()
                    Stored = 2
                end

                Test:Differs(Test.Target(StoreOne), Test.Target(StoreTwo), "the hash of the function that stores 1")
                Test:Equal(Stored, 0, "the number that the two functions stored")
            end,
        },
        {
            Name = "tells functions of the game apart",
            Level = "Core",
            Expect = "ten functions of the lobby that differ only in one text have ten different hashes, and each hash is the same in a second call",
            Fix = "Read the Proto of the function that you get. A table with data about the scripts that you compiled has nothing about a function of the game",
            Run = function(Test: Test)
                local Seen: { [string]: number } = {}

                for Number: number, v: any in Judge.PageFunctions(Test) do
                    local Hash = Test:Type(Test.Target(v), "string", `the hash of function {Number}`)

                    Test:Equal(Seen[Hash], nil, `the function with the same hash as function {Number}`)
                    Test:Equal(Test.Target(v), Hash, `the second hash of function {Number}`)
                    Seen[Hash] = Number
                end
            end,
        },
        {
            Name = "gives a copy of a game script the same hash",
            Level = "Core",
            Expect = "a function of a game module has the hash of the same function from a copy of the module with another name and no parent, and another function of the game has another hash",
            Fix = "Hash the code and the constants of the Proto. A number for each closure, or a hash of its address or its source name, is different for the copy",
            Run = function(Test: Test)
                local Original, Copy, Other = Debug.GameTwins(Test)
                local Hash = Test.Target(Original)

                Test:Differs(Copy, Original, "the function from the copy of the module")
                Test:Equal(Test.Target(Copy), Hash, "the hash of the function from the copy")
                Test:Differs(Test.Target(Other), Hash, "the hash of another function of the game")
            end,
        },
        {
            Name = "sees a different instruction",
            Level = "Core",
            Expect = "functions that return 1 and 2 have different hashes",
            Fix = "Hash the code array with sizecode * sizeof(Instruction) bytes. Small whole numbers are in the instruction LOADN and not in the constants",
            Run = function(Test: Test)
                Test:Differs(
                    Test.Target(function(): number
                        return 1
                    end),
                    Test.Target(function(): number
                        return 2
                    end),
                    "the hash of the function that returns 1"
                )
            end,
        },
        {
            Name = "sees a different string constant",
            Level = "Core",
            Expect = "functions that return different strings have different hashes",
            Fix = "Add each constant in k to the hash. The code array holds only the index of a constant",
            Run = function(Test: Test)
                Test:Differs(
                    Test.Target(function(): string
                        return "Constant"
                    end),
                    Test.Target(function(): string
                        return "Constant2"
                    end),
                    "the hash of the function that returns the first string"
                )
            end,
        },
        {
            Name = "sees a variable argument list",
            Level = "Core",
            Expect = "an empty function with () and an empty function with (...) have different hashes",
            Fix = "Add is_vararg and numparams to the hash, and use every instruction. A (...) function starts with PREPVARARGS",
            Run = function(Test: Test)
                Test:Differs(
                    Test.Target(function(): () end),
                    Test.Target(function(...: any): () end),
                    "the hash of the function with ()"
                )
            end,
        },
        {
            Name = "refuses C functions",
            Level = "Strict",
            Expect = "string.rep and a function from newcclosure raise an error",
            Fix = "Check isC on the closure and call luaL_argerror. A C closure has no proto, and l.p is in the same union as the native function, so do not read it. Do not look through a newcclosure wrapper",
            Run = function(Test: Test)
                Test:Type(Test.Target(Closures.Echo("Luau")), "string", "the hash of a Luau function")
                Test:Rejects("getfunctionhash(string.rep)", Test.Target, string.rep)

                if Test:Find("newcclosure") then
                    Test:Rejects(
                        "getfunctionhash with a function from newcclosure",
                        Test.Target,
                        Closures.Wrap(Test, Closures.Echo("Luau"))
                    )
                end
            end,
        },
        {
            Name = "ignores the captured values",
            Level = "Strict",
            Expect = "two closures of one function with different upvalues have the same hash",
            Fix = "Do not add uprefs to the hash. Upvalues belong to the closure and change while the script runs",
            Run = function(Test: Test)
                Test:Equal(
                    Test.Target(Closures.Echo("Two")),
                    Test.Target(Closures.Echo("One")),
                    "the hash of the second closure"
                )
            end,
        },
        {
            Name = "ignores the names",
            Level = "Strict",
            Expect = "other names for the function and its locals do not change the hash",
            Fix = "Leave out debugname and locvars. Do not hash the serialized bytecode, because it contains these names",
            Run = function(Test: Test)
                local function First(Left: number, Right: number): number
                    local Sum: number = Left + Right

                    return Sum * Left
                end

                local function Second(A: number, B: number): number
                    local Total: number = A + B

                    return Total * A
                end

                Test:Equal(Test.Target(Second), Test.Target(First), "the hash of the function with other names")
            end,
        },
        {
            Name = "reads a string after its zero byte",
            Level = "Strict",
            Expect = "string constants that differ only after a zero byte give different hashes",
            Fix = "Use the len field of the TString. strlen stops at the first zero byte",
            Run = function(Test: Test)
                Test:Differs(
                    Test.Target(function(): string
                        return "a\0b"
                    end),
                    Test.Target(function(): string
                        return "a\0c"
                    end),
                    "the hash of the function that returns the first string"
                )
            end,
        },
        {
            Name = "sees a different number constant",
            Level = "Strict",
            Expect = "functions that return 0.5 and 0.25 have different hashes",
            Fix = "Add the 8 bytes of each number constant, not only the strings. Numbers with a fraction are in k",
            Run = function(Test: Test)
                Test:Differs(
                    Test.Target(function(): number
                        return 0.5
                    end),
                    Test.Target(function(): number
                        return 0.25
                    end),
                    "the hash of the function that returns 0.5"
                )
            end,
        },
        {
            Name = "sees a change in a nested function",
            Level = "Strict",
            Expect = "outer functions that differ only in a string of their nested function have different hashes",
            Fix = "Go through the p array and add each child proto with the same algorithm, as the implementation does that the sUNC docs suggest",
            Run = function(Test: Test)
                local function First(): () -> string
                    return function(): string
                        return "Nested one"
                    end
                end

                local function Second(): () -> string
                    return function(): string
                        return "Nested two"
                    end
                end

                Test:Differs(Test.Target(Second), Test.Target(First), "the hash of the second outer function")
            end,
        },
        {
            Name = "gives a clone the same hash",
            Level = "Strict",
            Expect = "the result of clonefunction has the same hash as the original",
            Fix = "A clone shares the proto of the original. Hash the proto and nothing from the closure object",
            Run = function(Test: Test)
                local Original = Closures.Echo("Clone")

                Test:Equal(Test.Target(Closures.Copy(Test, Original)), Test.Target(Original), "the hash of the clone")
            end,
        },
        {
            Name = "finds the functions with the same code",
            Level = "Core",
            Expect = "for twelve functions of a game script, the hash is the same exactly when the code is the same",
            Fix = "Hash the instructions and the constants of the Proto. The address of the closure and the line must not change the hash",
            Run = function(Test: Test)
                local Functions: any = Judge.Sealed(Test).Twins

                if not Functions then
                    Test:Unproven("this version of the finalUNC lobby does not have functions with the same code")
                end

                Judge.CheckGroups(Test, "FunctionTwins", Functions, Test.Target)
            end,
        },
    },
}

return Definition
