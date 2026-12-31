local Bytes = require("@finalUNC/Support/Files/Bytes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"base64encode">

local function Check(Test: Test, Text: string, Want: string): ()
    Bytes.Equal(
        Test,
        Test:Runs(`base64encode of {Bytes.Label(Test, Text)}`, Test.Target, Text),
        Want,
        `the Base64 text of {Bytes.Label(Test, Text)}`
    )
end

local Definition: Types.Definition = {
    Name = "base64encode",
    Category = "Encoding",
    Tier = "Standard",
    Aliases = {
        "base64_encode",
        "base64.encode",
        "crypt.base64encode",
        "crypt.base64_encode",
        "crypt.base64.encode",
        "syn.crypt.base64.encode",
        "encodebase64",
    },
    Purpose = "Converts a string of any bytes to standard Base64 text",
    Signature = "base64encode(Data: string): string",
    Cases = {
        {
            Name = "matches the examples of RFC 4648 section 10",
            Level = "Core",
            Expect = '"f", "fo", "foo", "foob", "fooba" and "foobar" give the published text with the = signs',
            Fix = "Write 4 characters for each 3 bytes, and fill the last group with = signs. The zero byte at the end of a C string is not data",
            Run = function(Test: Test)
                for _, v: { string } in Bytes.Base64Examples do
                    Check(Test, v[1], v[2])
                end
            end,
        },
        {
            Name = "encodes the bytes after a zero byte (sUNC example)",
            Level = "Core",
            Expect = '"DummyString", a zero byte and a byte 2 give RHVtbXlTdHJpbmcAAg==',
            Fix = "Read the data with luaL_checklstring and use its length. The text RHVtbXlTdHJpbmc= means that strlen stopped at the zero byte",
            Run = function(Test: Test)
                Check(Test, "DummyString\0\2", "RHVtbXlTdHJpbmcAAg==")
            end,
        },
        {
            Name = "encodes all 256 byte values (computed vector)",
            Level = "Core",
            Expect = "the bytes from 0 to 255 give the correct 344 characters",
            Fix = "Shift the bytes as unsigned char. A signed char fills the high bits with 1 for each byte above 127",
            Run = function(Test: Test)
                Check(Test, Bytes.All, Bytes.AllBase64)
            end,
        },
        {
            Name = "encodes random bytes that another decoder can read",
            Level = "Core",
            Expect = "a decoder inside finalUNC gets the same bytes back, for each length from 1 to 64",
            Fix = "Calculate the text from the data of this call. Handle the three cases at the end: no =, one = and two =",
            Run = function(Test: Test)
                for Length: number = 1, 64 do
                    local Text: string = Bytes.Noise(Length)
                    local Result = Test:Type(Test:Runs("base64encode", Test.Target, Text), "string", "the result")

                    Test:Equal(#Result, math.ceil(Length / 3) * 4, `the number of characters for {Length} bytes`)
                    Test:Equal(Bytes.FromBase64(Result), Text, `the {Length} bytes after both conversions`)
                end
            end,
        },
        {
            Name = "adds no line breaks (RFC 4648 section 3.1)",
            Level = "Core",
            Expect = "100 bytes give one line of 136 characters",
            Fix = "Turn line breaks off: Base64Encoder(sink, false) in Crypto++, BIO_FLAGS_BASE64_NO_NL in OpenSSL, CRYPT_STRING_NOCRLF in CryptBinaryToStringA",
            Run = function(Test: Test)
                Check(Test, string.rep("a", 100), `{string.rep("YWFh", 33)}YQ==`)
            end,
        },
        {
            Name = "uses the standard alphabet with + and / (RFC 4648 section 4)",
            Level = "Strict",
            Expect = "the bytes FB EF FF give ++//",
            Fix = "Use + for 62 and / for 63. The characters - and _ belong to the URL alphabet in section 5 of the RFC",
            Run = function(Test: Test)
                Check(Test, "\xFB\xEF\xFF", "++//")
            end,
        },
        {
            Name = "gives an empty string for an empty string (RFC 4648 section 10)",
            Level = "Strict",
            Expect = "no bytes give no characters, without an error",
            Fix = "Return an empty string when the length is 0. Do not treat an empty string as a missing argument",
            Run = function(Test: Test)
                Check(Test, "", "")
            end,
        },
        {
            Name = "encodes one million bytes (computed vector)",
            Level = "Strict",
            Expect = "1000002 bytes give 1333336 correct characters",
            Fix = "Allocate (Length + 2) / 3 * 4 bytes for the output. Do not use a buffer of a fixed size",
            Run = function(Test: Test)
                Check(Test, string.rep("abc", 333334), string.rep("YWJj", 333334))
            end,
        },
        {
            Name = "refuses data that is not text",
            Level = "Strict",
            Expect = "nil and a table raise an error",
            Fix = "Read argument 1 with luaL_checklstring. lua_tolstring gives a null pointer for these types, and the client can crash",
            Run = function(Test: Test)
                Test:Rejects("base64encode(nil)", Test.Target, nil)
                Test:Rejects("base64encode of a table", Test.Target, {})
            end,
        },
        {
            Name = "gives the right result for new random data",
            Level = "Core",
            Expect = "the base64 text of data that nobody has seen before is right",
            Fix = "Encode the bytes of this call. A table of known results does not have new data",
            Run = function(Test: Test)
                Judge.CheckPuzzle(Test, "base64encode", function(Input: string): unknown
                    return Test.Target(Input)
                end)
            end,
        },
    },
}

return Definition
