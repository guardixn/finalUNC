local Bytes = require("@finalUNC/Support/Files/Bytes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"base64decode">

local function Check(Test: Test, Text: string, Want: string): ()
    Bytes.Equal(
        Test,
        Test:Runs(`base64decode of {Bytes.Label(Test, Text)}`, Test.Target, Text),
        Want,
        `the bytes of {Bytes.Label(Test, Text)}`
    )
end

local Definition: Types.Definition = {
    Name = "base64decode",
    Category = "Encoding",
    Tier = "Standard",
    Aliases = {
        "base64_decode",
        "base64.decode",
        "crypt.base64decode",
        "crypt.base64_decode",
        "crypt.base64.decode",
        "syn.crypt.base64.decode",
    },
    Purpose = "Converts standard Base64 text back to the original bytes",
    Signature = "base64decode(Data: string): string",
    Cases = {
        {
            Name = "matches the examples of RFC 4648 section 10",
            Level = "Core",
            Expect = 'the published texts give "f", "fo", "foo", "foob", "fooba" and "foobar" with the exact length',
            Fix = "Turn each 4 characters into 3 bytes, then subtract the number of = signs from the length. Extra zero bytes at the end mean that this step is missing",
            Run = function(Test: Test)
                for _, v: { string } in Bytes.Base64Examples do
                    Check(Test, v[2], v[1])
                end
            end,
        },
        {
            Name = "keeps zero bytes (computed vectors)",
            Level = "Core",
            Expect = "AA== gives one zero byte, AAAA gives three, and YQBi gives a, 0, b",
            Fix = "Push the result with lua_pushlstring and the decoded length. lua_pushstring stops at the first zero byte",
            Run = function(Test: Test)
                Check(Test, "AA==", "\0")
                Check(Test, "AAAA", "\0\0\0")
                Check(Test, "YQBi", "a\0b")
            end,
        },
        {
            Name = "decodes all 256 byte values (computed vector)",
            Level = "Core",
            Expect = "a text of 344 characters gives the bytes from 0 to 255 in order",
            Fix = "Build the bytes from unsigned values. Do not convert the result to another text encoding such as UTF-8",
            Run = function(Test: Test)
                Check(Test, Bytes.AllBase64, Bytes.All)
            end,
        },
        {
            Name = "gives back the data of base64encode",
            Level = "Core",
            Expect = "random bytes of each length from 1 to 64 come back without a change",
            Fix = "Handle the three cases at the end of the text: no =, one =, and two =. Use the same alphabet as base64encode",
            Run = function(Test: Test)
                local Encode = Test:Need("base64encode")

                for Length: number = 1, 64 do
                    local Text: string = Bytes.Noise(Length)

                    Test:Equal(
                        Test:Runs(
                            "base64decode of the encoded text",
                            Test.Target,
                            (Test:Runs("base64encode", Encode, Text))
                        ),
                        Text,
                        `the data with the length {Length} after both conversions`
                    )
                end
            end,
        },
        {
            Name = "reads + and / (RFC 4648 section 4)",
            Level = "Strict",
            Expect = "++// gives the bytes FB EF FF",
            Fix = "Map + to 62 and / to 63 in the decode table. The characters - and _ belong to the URL alphabet in section 5 of the RFC",
            Run = function(Test: Test)
                Check(Test, "++//", "\xFB\xEF\xFF")
            end,
        },
        {
            Name = "gives an empty string for an empty string (RFC 4648 section 10)",
            Level = "Strict",
            Expect = "no characters give no bytes, without an error",
            Fix = "Return an empty string when the length is 0. Code that reads the last two characters to count the = signs reads before the start of an empty text",
            Run = function(Test: Test)
                Check(Test, "", "")
            end,
        },
        {
            Name = "gives no wrong bytes for a character outside of the alphabet (RFC 4648 section 3.3)",
            Level = "Strict",
            Expect = 'YW*JjZA== raises an error or gives nil. A decoder that leaves out the star and gives "abcd" is also accepted',
            Fix = "Look up each character, and raise an error for one that is not in the alphabet. Do not read it as 0, and do not stop at it and return the first part, because the script cannot see the damage",
            Run = function(Test: Test)
                local Success: boolean, Result = Test:Try(Test.Target, "YW*JjZA==")

                if Success and Result ~= nil then
                    Test:Equal(Result, "abcd", "the bytes of a text with a star in it")
                    Test:Note(
                        "this decoder leaves out unknown characters. The RFC wants an error, as in EncodingService:Base64Decode"
                    )
                end
            end,
        },
        {
            Name = "decodes one million characters (computed vector)",
            Level = "Strict",
            Expect = "1000000 characters give 750000 correct bytes",
            Fix = "Allocate Length / 4 * 3 bytes for the output. Do not use a buffer of a fixed size",
            Run = function(Test: Test)
                Check(Test, string.rep("YWJj", 250000), string.rep("abc", 250000))
            end,
        },
        {
            Name = "refuses data that is not text",
            Level = "Strict",
            Expect = "nil and a table raise an error",
            Fix = "Read argument 1 with luaL_checklstring. lua_tolstring gives a null pointer for these types, and the client can crash",
            Run = function(Test: Test)
                Test:Rejects("base64decode(nil)", Test.Target, nil)
                Test:Rejects("base64decode of a table", Test.Target, {})
            end,
        },
        {
            Name = "gives the right result for new random data",
            Level = "Core",
            Expect = "a base64 text that nobody has seen before gives its data",
            Fix = "Decode the text of this call. A table of known results does not have new data",
            Run = function(Test: Test)
                Judge.CheckPuzzle(Test, "base64decode", function(Input: string): unknown
                    return Test.Target(Input)
                end)
            end,
        },
    },
}

return Definition
