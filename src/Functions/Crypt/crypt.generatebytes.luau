local Bytes = require("@finalUNC/Support/Files/Bytes")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"crypt.generatebytes">

local Definition: Types.Definition = {
    Name = "crypt.generatebytes",
    Category = "Crypt",
    Tier = "Standard",
    Purpose = "Returns the given number of random bytes as Base64 text",
    Signature = "crypt.generatebytes(Size: number): string",
    Cases = {
        {
            Name = "encodes exactly the requested number of bytes (RFC 4648)",
            Level = "Core",
            Expect = "the length of the text and the number of = signs match a size of 1, 2, 3, 16, 32, 100 and 512 bytes",
            Fix = "Make Size random bytes first, then encode them. Size is the number of bytes before the encoding, not the length of the text",
            Run = function(Test: Test)
                for _, Size: number in { 1, 2, 3, 16, 32, 100, 512 } do
                    local What: string = `the result of crypt.generatebytes({Size})`
                    local Result: string = Test:Type(Test:Runs(What, Test.Target, Size), "string", What)

                    Test:Equal(#Result, math.ceil(Size / 3) * 4, `the length of the Base64 text for the size {Size}`)
                    Test:Equal(
                        #(string.match(Result, "=*$") or ""),
                        (3 - Size % 3) % 3,
                        `the number of = signs for the size {Size}`
                    )
                end
            end,
        },
        {
            Name = "contains only Base64 characters (RFC 4648 section 4)",
            Level = "Core",
            Expect = "512 bytes give one line with only A-Z, a-z, 0-9, +, / and = at the end",
            Fix = "Use the standard alphabet and turn line breaks off: Base64Encoder(sink, false) in Crypto++, or BIO_FLAGS_BASE64_NO_NL in OpenSSL",
            Run = function(Test: Test)
                local Result =
                    Test:Type(Test:Runs("crypt.generatebytes(512)", Test.Target, 512), "string", "the result")

                Test:Equal(string.match(Result, "^[%w+/]*=?=?$"), Result, "the part of the result that is Base64")
            end,
        },
        {
            Name = "returns new bytes on each call",
            Level = "Core",
            Expect = "32 calls in a row give 32 different results of 16 bytes",
            Fix = "Call BCryptGenRandom with BCRYPT_USE_SYSTEM_PREFERRED_RNG for each call. Do not seed a generator with the time in each call",
            Run = function(Test: Test)
                Bytes.CheckFresh(Test, "the result of crypt.generatebytes(16)", function(): string
                    return Test.Target(16)
                end)
            end,
        },
        {
            Name = "makes bytes of all values",
            Level = "Strict",
            Expect = "512 decoded bytes have more than 150 different values (about 221 are normal)",
            Fix = "Encode raw random bytes. If you encode random letters or hexadecimal digits, each byte has only 4 to 6 bits of randomness",
            Run = function(Test: Test)
                local Decode = Test:Need("base64decode")
                local Raw = Test:Runs(
                    "base64decode of the result",
                    Decode,
                    Test:Runs("crypt.generatebytes(512)", Test.Target, 512)
                )

                Test:Type(Raw, "string", "the decoded bytes")
                Test:Equal(#Raw, 512, "the number of decoded bytes")

                local Count: number = Bytes.CountKinds(Raw)

                if Count <= 150 then
                    Test:Fail(
                        "the number of different byte values in 512 random bytes",
                        "more than 150",
                        tostring(Count)
                    )
                end
            end,
        },
        {
            Name = "gives no default amount for zero or a negative size",
            Level = "Strict",
            Expect = "the sizes 0 and -1 raise an error or give an empty string. One byte is also accepted, because Real documents it",
            Fix = 'Check the range of the number before you cast it to size_t. The value -1 becomes the largest size_t, and the client can crash. Do not read 0 as "no size given"',
            Run = function(Test: Test)
                for _, Size: number in { 0, -1 } do
                    local Success: boolean, Result = Test:Try(Test.Target, Size)

                    if not Success or Result == "" then
                        continue
                    end

                    if type(Result) ~= "string" or not string.find(Result, "^[%w+/][%w+/]==$") then
                        Test:Fail(
                            `the result of crypt.generatebytes({Size})`,
                            "an error, an empty string or one byte in Base64",
                            Test.Describe(Result)
                        )
                    end

                    Test:Note(
                        `the size {Size} gives one byte. An error is better, because it shows the mistake of the script`
                    )
                end
            end,
        },
    },
}

return Definition
