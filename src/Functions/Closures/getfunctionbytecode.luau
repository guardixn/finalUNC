local Closures = require("@finalUNC/Support/Closures/Closures")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getfunctionbytecode">

local OldestVersion: number = 3
local NewestVersion: number = 31

local function Contains(Test: Test, Data: unknown, Marker: string, What: string): ()
    local Text = Test:Type(Data, "string", "the bytecode")

    Test:True(string.find(Text, Marker, 1, true) ~= nil, What)
end

local Definition: Types.Definition = {
    Name = "getfunctionbytecode",
    Category = "Closures",
    Tier = "Extended",
    Aliases = { "get_function_bytecode", "dumpbytecode", "dumpfunction" },
    Purpose = "Returns the Luau bytecode of a function as a binary string",
    Signature = "getfunctionbytecode(Target: (...any) -> ...any): string",
    Cases = {
        {
            Name = "returns binary data",
            Level = "Core",
            Expect = "a string of more than 8 bytes for a small function",
            Fix = "Serialize the proto and return it with lua_pushlstring. lua_pushstring stops at the first zero byte",
            Run = function(Test: Test)
                local Data = Test:Type(
                    Test.Target(function(): number
                        return 1
                    end),
                    "string",
                    "the bytecode"
                )

                Test:True(#Data > 8, "the bytecode has more than 8 bytes")
            end,
        },
        {
            Name = "depends on the function",
            Level = "Core",
            Expect = "one function gives the same bytes twice, and a function with other code gives other bytes",
            Fix = "Read the proto of the function that you get as the argument. Do not return the bytecode of the calling script or a fixed string",
            Run = function(Test: Test)
                local function First(): number
                    return 1
                end

                local function Second(): number
                    return 2
                end

                local Data = Test.Target(First)

                Test:Equal(Test.Target(First), Data, "the second result for one function")
                Test:Differs(Test.Target(Second), Data, "the result for another function")
            end,
        },
        {
            Name = "contains the strings of the function",
            Level = "Core",
            Expect = "a text that a function stores is in the data, although the function returns nothing and never runs",
            Fix = "Serialize the arrays code and k of the Proto, and write the string table: a count, then for each string its length as a varint and its bytes. Return the data as it is, without encryption or encoding. Never call the function to find out what it does",
            Run = function(Test: Test)
                local Stored: string? = nil

                local function Store(): ()
                    Stored = "a lantern on the porch"
                end

                Contains(Test, Test.Target(Store), "a lantern on the porch", "whether the bytecode contains the string")
                Test:Equal(Stored, nil, "the text that the function stored")
            end,
        },
        {
            Name = "reads functions of the game",
            Level = "Core",
            Expect = "the bytecode of ten functions of the lobby has the ten words that the server put into them. In other games, the bytecode of a default function of Roblox has its text",
            Fix = "Serialize the Proto of the function that you get. Saved source or saved bytecode of the scripts that you compiled has nothing about a function of the game",
            Run = function(Test: Test)
                Judge.CheckGameText(Test, Test.Target)
            end,
        },
        {
            Name = "refuses a C function",
            Level = "Core",
            Expect = "string.rep raises an error",
            Fix = "Check isC on the closure and call luaL_argerror. A C function has no bytecode",
            Run = function(Test: Test)
                Test:Type(Test.Target(Closures.Echo("Luau")), "string", "the bytecode of a Luau function")
                Test:Rejects("getfunctionbytecode(string.rep)", Test.Target, string.rep)
            end,
        },
        {
            Name = "contains only this function",
            Level = "Strict",
            Expect = "the string of another function in the same script is not in the data",
            Fix = "Write only the proto of the target and its children, with a new string table. Do not return the bytecode of the whole script",
            Run = function(Test: Test)
                local function Other(): string
                    return "snow on the old bridge"
                end

                local Data = Test.Target(function(): string
                    return "a letter without a stamp"
                end)

                Test:Type(Data, "string", "the bytecode")
                Test:Equal(Other(), "snow on the old bridge", "the result of the other function")
                Test:Equal(
                    string.find(Data, "snow on the old bridge", 1, true),
                    nil,
                    "the position of the string of the other function in the bytecode"
                )
            end,
        },
        {
            Name = "contains the nested functions",
            Level = "Strict",
            Expect = "the string of a nested function is in the data of the outer function",
            Fix = "Write each proto in the p array too, and put the children before their parent",
            Run = function(Test: Test)
                local Data = Test.Target(function(): () -> string
                    return function(): string
                        return "bread for the winter birds"
                    end
                end)

                Contains(
                    Test,
                    Data,
                    "bread for the winter birds",
                    "whether the bytecode contains the string of the nested function"
                )
            end,
        },
        {
            Name = "keeps a string with a zero byte",
            Level = "Strict",
            Expect = "a string constant with a zero byte in it is complete",
            Fix = "Write the len field of the TString and that many bytes. strlen gives a length that is too small",
            Run = function(Test: Test)
                local Data = Test.Target(function(): string
                    return "warm\0tea"
                end)

                Contains(Test, Data, "warm\0tea", "whether the bytecode contains the complete string")
            end,
        },
        {
            Name = "starts with a Luau version",
            Level = "Strict",
            Expect = "the first byte is a bytecode version from 3 to 31. Luau 0.751 reads the versions 3 to 14, and the rest is for later versions",
            Fix = "Write the version byte first. Byte 0 marks the error text of the compiler, which you must raise with luaL_error. Other values mean that this is not Luau bytecode",
            Run = function(Test: Test)
                local Data = Test:Type(Test.Target(Closures.Echo("Luau")), "string", "the bytecode")
                local Version: number = string.byte(Data, 1) or 0

                if Version < OldestVersion or Version > NewestVersion then
                    Test:Fail(
                        "the first byte of the bytecode",
                        `a number from {OldestVersion} to {NewestVersion}`,
                        tostring(Version)
                    )
                end
            end,
        },
        {
            Name = "refuses a value that is not a function",
            Level = "Strict",
            Expect = "a number and a table raise an error",
            Fix = "Check the argument with luaL_checktype(L, 1, LUA_TFUNCTION)",
            Run = function(Test: Test)
                for _, v: any in { 5, {} } do
                    Test:Rejects(`getfunctionbytecode with a {type(v)}`, Test.Target, v)
                end
            end,
        },
    },
}

return Definition
