local Bytes = require("@finalUNC/Support/Files/Bytes")
local Crypt = require("@finalUNC/Support/Files/Crypt")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"crypt.hmac">

type Form = {
    KeyFirst: boolean,
    IsHex: boolean,
}

local Question: string = "what do ya want for nothing?"
local Answer: string = "W9zBRr9gdU5qBCQmCJV1x1oAPwidJzmDnexYuWTsOEM="
local LongKey: string = "Test Using Larger Than Block-Size Key - Hash Key First"
local LongBoth: string =
    "This is a test using a larger than block-size key and a larger than block-size data. The key needs to be hashed before being used by the HMAC algorithm."

local Causes: { [string]: string } = {
    ["aJoaD6GDJZ4CLE13pOsIEKlOkJDRMsX4cyzM4rNuNiE="] = "this is a plain hash of the key followed by the data, so there is no HMAC",
    ["NWJkY2MxNDZiZjYwNzU0ZTZhMDQyNDI2MDg5NTc1Yzc1YTAwM2YwODlkMjczOTgzOWRlYzU4Yjk2NGVjMzg0Mw=="] = "this is the Base64 of the hexadecimal text. Encode the raw bytes",
}

local Forms: { Form } = {
    { KeyFirst = true, IsHex = false },
    { KeyFirst = false, IsHex = true },
    { KeyFirst = true, IsHex = true },
    { KeyFirst = false, IsHex = false },
}

local function Name(Test: Test, Algorithm: string): string
    return Crypt.Spell(Algorithm, function(Spelling: string): string
        return Test.Target("Jefe", "abc", Spelling)
    end)
end

local function Call(Test: Test, Form: Form, Algorithm: string, Key: string, Text: string): unknown
    local First: string, Second: string = Key, Text

    if not Form.KeyFirst then
        First, Second = Text, Key
    end

    local Code: unknown = Test.Target(First, Second, Name(Test, Algorithm))

    return Form.IsHex and type(Code) == "string" and string.lower(Code) or Code
end

local function Encode(Form: Form, Code: string): string
    return Form.IsHex and Bytes.ToHex(Bytes.FromBase64(Code)) or Code
end

local function FindForm(Test: Test): Form
    for _, v: Form in Forms do
        local Success: boolean, Code: unknown = pcall(function(): unknown
            return Call(Test, v, "sha256", "Jefe", Question)
        end)

        if Success and Code == Encode(v, Answer) then
            return v
        end
    end

    return Forms[1]
end

local function Sign(Test: Test, Algorithm: string, Key: string, Text: string): unknown
    return Test:Runs(`crypt.hmac with {Algorithm}`, function(): unknown
        return Call(Test, FindForm(Test), Algorithm, Key, Text)
    end)
end

local function Check(Test: Test, Algorithm: string, Key: string, Text: string, Want: string, What: string): ()
    Bytes.Equal(Test, Sign(Test, Algorithm, Key, Text), Encode(FindForm(Test), Want), What, Causes)
end

local Definition: Types.Definition = {
    Name = "crypt.hmac",
    Category = "Crypt",
    Tier = "Standard",
    Purpose = "Calculates a keyed authentication code (HMAC) of a string and returns it as text",
    Signature = "crypt.hmac(Key: string, Data: string, Algorithm: string): string",
    Cases = {
        {
            Name = "matches RFC 4231 test case 2",
            Level = "Core",
            Expect = 'the key "Jefe" gives the published HMAC-SHA-256 code. The order (Data, Key) and hexadecimal text are also accepted, because no standard defines them',
            Fix = "Read the key from argument 1 and the data from argument 2, which is the order of Volt, Real and Solara. Build H((K xor 0x5c) + H((K xor 0x36) + data)), then encode the 32 raw bytes as Base64",
            Run = function(Test: Test)
                local Form: Form = FindForm(Test)
                local Order: string = Form.KeyFirst and "(Key, Data)" or "(Data, Key)"

                Check(Test, "sha256", "Jefe", Question, Answer, "the code of RFC 4231 test case 2")

                if Form ~= Forms[1] then
                    Test:Note(
                        `the order here is {Order}, with {Form.IsHex and "hexadecimal text" or "Base64"}. Most executors use (Key, Data) with Base64`
                    )
                end
            end,
        },
        {
            Name = "uses a binary key as it is (RFC 4231 test case 1)",
            Level = "Core",
            Expect = "a key of 20 bytes with the value 0x0B gives the published code",
            Fix = "Use the bytes of the key without a change. The key of crypt.hmac is not Base64, unlike the key of crypt.encrypt",
            Run = function(Test: Test)
                Check(
                    Test,
                    "sha256",
                    string.rep("\x0B", 20),
                    "Hi There",
                    "sDRMYdjbOFNcqK/OrwvxK4gdwgDJgz2nJuk3bC4yz/c=",
                    "the code of RFC 4231 test case 1"
                )
            end,
        },
        {
            Name = "gives a different code for a different key",
            Level = "Core",
            Expect = "two keys give two codes for the same data",
            Fix = "Mix the key into the inner and the outer hash. A code without the key protects nothing",
            Run = function(Test: Test)
                local Key: string, Text: string = Test:Random(24), Test:Random(24)
                local First = Test:Type(Sign(Test, "sha256", Key, Text), "string", "the code of the first key")

                Test:Differs(Sign(Test, "sha256", `{Key}x`, Text), First, "the code of the second key")
            end,
        },
        {
            Name = "reads long binary data (RFC 4231 test cases 3 and 4)",
            Level = "Strict",
            Expect = "50 bytes of 0xDD and 50 bytes of 0xCD give the published codes",
            Fix = "Pass the data as unsigned bytes with their length. The inner hash covers one 64-byte key block and then all data bytes",
            Run = function(Test: Test)
                Check(
                    Test,
                    "sha256",
                    string.rep("\xAA", 20),
                    string.rep("\xDD", 50),
                    "dz6pHjaADkaFTbjr0JGBpylZCYs++MEi2WNVFM7VZf4=",
                    "the code of RFC 4231 test case 3"
                )
                Check(
                    Test,
                    "sha256",
                    string.sub(Bytes.All, 2, 26),
                    string.rep("\xCD", 50),
                    "glWKOJpEPA6kzIGYmfIIOoXw+qPlePgHei4/9GcpZls=",
                    "the code of RFC 4231 test case 4"
                )
            end,
        },
        {
            Name = "hashes a key that is longer than the block (RFC 4231 test cases 6 and 7)",
            Level = "Strict",
            Expect = "a key of 131 bytes gives the published codes for sha256 and sha512",
            Fix = "Replace a key that is longer than the block with its own digest. Do not cut it to the block size",
            Run = function(Test: Test)
                local Key: string = string.rep("\xAA", 131)

                Check(
                    Test,
                    "sha256",
                    Key,
                    LongKey,
                    "YOQxWR7gtn8Niiaqy/W3f44LxiE3KMUUBUYEDw7jf1Q=",
                    "the sha256 code of test case 6"
                )
                Check(
                    Test,
                    "sha256",
                    Key,
                    LongBoth,
                    "mwn/pxuUL8snY1+81bDpRL/cY2RPBxOTin9RU1w6NeI=",
                    "the sha256 code of test case 7"
                )
                Check(
                    Test,
                    "sha512",
                    Key,
                    LongKey,
                    "gLJCY8fBo+u3FJPB3XvotJtG0fQbSu7BEhsBN4P481JrVtA34F8lmL0P0iFdah5SleZPc/Y/CuyLkVqYXXhlmA==",
                    "the sha512 code of test case 6"
                )
                Check(
                    Test,
                    "sha512",
                    Key,
                    LongBoth,
                    "43tqd13Ifbqk36n5bl4//d69cfiGcomGXfWjLSDNyUS2AiysPEmCsQ1e61XD5N4VE0Z2+23gRGBlyXRA+oxqWA==",
                    "the sha512 code of test case 7"
                )
            end,
        },
        {
            Name = "hashes the key only above 64 bytes (computed RFC 2104 vectors)",
            Level = "Strict",
            Expect = "a key of exactly 64 bytes stays as it is, and a key of 65 bytes is hashed first",
            Fix = 'Compare the key length with "larger than", not "larger than or equal to", the block size',
            Run = function(Test: Test)
                Check(
                    Test,
                    "sha256",
                    string.rep("\xAA", 64),
                    "Hi There",
                    "6+804T0KD+BFk9BDvHqGUQbbBgQhHUBMGCBthi5deFI=",
                    "the code with a key of 64 bytes"
                )
                Check(
                    Test,
                    "sha256",
                    string.rep("\xAA", 65),
                    "Hi There",
                    "AK9sQjQLmeLh2aHN8VR75DH+LpurMhXGjQE7qFiJGSc=",
                    "the code with a key of 65 bytes"
                )
            end,
        },
        {
            Name = "supports md5 and sha1 (RFC 2202 test cases 1 and 2)",
            Level = "Strict",
            Expect = "HMAC-MD5 and HMAC-SHA-1 give the published codes",
            Fix = "Use the algorithm from argument 3 for the inner hash and for the outer hash. Both have a block of 64 bytes",
            Run = function(Test: Test)
                Check(
                    Test,
                    "md5",
                    string.rep("\x0B", 16),
                    "Hi There",
                    "kpRyejY4uxwT9I74FYv8nQ==",
                    "the md5 code of test case 1"
                )
                Check(Test, "md5", "Jefe", Question, "dQx4PmqwtQPqqG4xCl23OA==", "the md5 code of test case 2")
                Check(
                    Test,
                    "sha1",
                    string.rep("\x0B", 20),
                    "Hi There",
                    "thcxhlUFcmTii8C2+zeMjvFGvgA=",
                    "the sha1 code of test case 1"
                )
                Check(Test, "sha1", "Jefe", Question, "7/zfauXrL6LSdBbV8YTfnCWafHk=", "the sha1 code of test case 2")
            end,
        },
        {
            Name = "uses a block of 128 bytes for sha384 and sha512 (RFC 4231 test cases 1 and 2)",
            Level = "Strict",
            Expect = "HMAC-SHA-384 and HMAC-SHA-512 give the published codes",
            Fix = "Fill the key to the block size of the algorithm. SHA-384 and SHA-512 have a block of 128 bytes, not 64",
            Run = function(Test: Test)
                local Key: string = string.rep("\x0B", 20)

                Check(
                    Test,
                    "sha384",
                    Key,
                    "Hi There",
                    "r9A5RNhIlWJrCCX0q0aQfxX52tvkEB7GgqoDTHzrxZz66p6pB27ef0rxUuiy+py2",
                    "the sha384 code of test case 1"
                )
                Check(
                    Test,
                    "sha384",
                    "Jefe",
                    Question,
                    "r0XS43ZIQDFhf3jStYprG5x+9GT1oBtH5C7Dc2MiRF6OIkDKXmnix4syOez6shZJ",
                    "the sha384 code of test case 2"
                )
                Check(
                    Test,
                    "sha512",
                    Key,
                    "Hi There",
                    "h6p83qXvYZ1P8LQkGh1ssCN59OLOTsJ4etCzBUXhfN7aqDO31rinAgOLJ06uo/Tkvp2RTuth8XAuaWwgOhJoVA==",
                    "the sha512 code of test case 1"
                )
                Check(
                    Test,
                    "sha512",
                    "Jefe",
                    Question,
                    "Fkt6e/z4GeLjlfvnO1bgo4e9ZCIugx/WECcM1+olBVSXWL91wFqZSm0DT2X48Ob9yuqxo01Ka0tjbgcKOLznNw==",
                    "the sha512 code of test case 2"
                )
            end,
        },
        {
            Name = "reads the key and the data after a zero byte (computed vector)",
            Level = "Strict",
            Expect = "a zero byte in the key and in the data counts as a normal byte",
            Fix = "Read both arguments with luaL_checklstring and keep both lengths. strlen stops at the first zero byte",
            Run = function(Test: Test)
                Check(
                    Test,
                    "sha256",
                    "k\0x",
                    "d\0y",
                    "Pu+gJl9Ja7Qh9oImdo+9lricinkpYAoo7utqmR+LzDg=",
                    "the code of a key and data with zero bytes"
                )
            end,
        },
        {
            Name = "refuses an unknown algorithm",
            Level = "Strict",
            Expect = 'the name "not-a-hash" raises an error or gives nil, and never a code',
            Fix = "Remove the default branch of the algorithm lookup. A silent fallback gives codes that no other program can check",
            Run = function(Test: Test)
                Test:GivesNone("crypt.hmac with an unknown algorithm", Test.Target, "Jefe", Question, "not-a-hash")
            end,
        },
    },
}

return Definition
