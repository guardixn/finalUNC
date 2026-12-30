local Bytes = require("@finalUNC/Support/Files/Bytes")
local Crypt = require("@finalUNC/Support/Files/Crypt")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"crypt.generatekey">

local Definition: Types.Definition = {
    Name = "crypt.generatekey",
    Category = "Crypt",
    Tier = "Standard",
    Purpose = "Returns a new random 256-bit AES key as Base64 text for crypt.encrypt",
    Signature = "crypt.generatekey(): string",
    Cases = {
        {
            Name = "returns 32 bytes as Base64 (RFC 4648)",
            Level = "Core",
            Expect = "the key has 44 characters: 43 Base64 characters and one = sign",
            Fix = "Make 32 random bytes, then encode them. 32 characters are only 24 bytes, 24 characters are a 128-bit key, and 64 characters are hexadecimal",
            Run = function(Test: Test)
                local Key = Test:Type(Test:Runs("crypt.generatekey()", Test.Target), "string", "the key")

                Test:Equal(#Key, 44, "the length of the key text")
                Test:Equal(string.match(Key, "^[%w+/]+=$"), Key, "the part of the key that is Base64")
            end,
        },
        {
            Name = "returns a new key on each call",
            Level = "Core",
            Expect = "32 calls in a row give 32 different keys",
            Fix = "Make the key inside the function with BCryptGenRandom. Do not make one key when the executor starts, and do not seed with the time",
            Run = function(Test: Test)
                Bytes.CheckFresh(Test, "the result of crypt.generatekey()", function(): string
                    return Test.Target()
                end)
            end,
        },
        {
            Name = "works with crypt.encrypt and crypt.decrypt",
            Level = "Core",
            Expect = "crypt.encrypt accepts the key without a change, and crypt.decrypt gives the text back with it",
            Fix = "Use the same Base64 alphabet and the same key size in the three functions: 32 bytes, encoded one time",
            Run = function(Test: Test)
                local Encrypt, Decrypt = Test:Need("crypt.encrypt"), Test:Need("crypt.decrypt")
                local Key, Text: string = Test:Runs("crypt.generatekey()", Test.Target), Test:Random(40)
                local Cipher: string, IV = Crypt.Encrypt(Test, Encrypt, Text, Key, Crypt.IV)

                Test:Differs(Cipher, Text, "the ciphertext")
                Test:Equal(
                    Test:Runs("crypt.decrypt with the same key", Decrypt, Cipher, Key, IV),
                    Text,
                    "the decrypted text"
                )
            end,
        },
        {
            Name = "makes keys from random bytes",
            Level = "Strict",
            Expect = "32 decoded keys (1024 bytes) have more than 200 different byte values (about 251 are normal)",
            Fix = "Encode raw random bytes. If you encode random letters or hexadecimal digits, the key has much less than 256 bits of randomness",
            Run = function(Test: Test)
                local Decode = Test:Need("base64decode")
                local Pieces: { string } = {}

                for _ = 1, 32 do
                    local Raw =
                        Test:Runs("base64decode of the key", Decode, Test:Runs("crypt.generatekey()", Test.Target))

                    Test:Type(Raw, "string", "the decoded key")
                    Test:Equal(#Raw, 32, "the number of bytes in the decoded key")
                    table.insert(Pieces, Raw)
                end

                local Count: number = Bytes.CountKinds(table.concat(Pieces))

                if Count <= 200 then
                    Test:Fail("the number of different byte values in 32 keys", "more than 200", tostring(Count))
                end
            end,
        },
    },
}

return Definition
