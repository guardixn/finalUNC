local Bytes = require("@finalUNC/Support/Files/Bytes")
local Crypt = require("@finalUNC/Support/Files/Crypt")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"crypt.decrypt">

local Causes: { [string]: string } = {
    [`test{string.rep("\12", 12)}`] = "the 12 padding bytes are still in the text",
    ["dGVzdA=="] = "this is the correct text, but it is Base64",
    ["a"] = "the text ends at the zero byte, so the result came from lua_pushstring",
}

local function Decrypt(Test: Test, Text: string, IV: string, Mode: string?): string
    return Crypt.Decrypt(Test, Test.Target, Text, Crypt.Key, IV, Mode)
end

local function CheckMode(Test: Test, Mode: string): ()
    Crypt.NeedMode(Test, "Text", Mode)
    Test:Equal(
        Decrypt(Test, Crypt.Modes[Mode].Text, Crypt.Modes[Mode].IV, Mode),
        Crypt.Plain,
        `the {Mode} plain text of NIST SP 800-38A`
    )
end

local Definition: Types.Definition = {
    Name = "crypt.decrypt",
    Category = "Crypt",
    Tier = "Extended",
    Purpose = "Decrypts the Base64 ciphertext of crypt.encrypt and returns the original text",
    Signature = "crypt.decrypt(Data: string, Key: string, IV: string, Mode: string?): string",
    Cases = {
        {
            Name = "decrypts the AES-256 CBC vector of NIST SP 800-38A F.2.6",
            Level = "Core",
            Expect = "the published ciphertext with a PKCS#7 block gives the 64 raw bytes of the NIST plain text",
            Fix = "Decode the data, the key and the IV from Base64, run AES-256 in CBC mode, which is the default when argument 4 is missing, remove the padding, and return the raw bytes",
            Run = function(Test: Test)
                Test:Equal(
                    Decrypt(Test, Crypt.Modes.CBC.Text, Crypt.IV),
                    Crypt.Plain,
                    "the plain text of NIST SP 800-38A"
                )
            end,
        },
        {
            Name = "removes the padding (computed AES-256 CBC vectors)",
            Level = "Core",
            Expect = 'one block gives "test" with 4 bytes, and two blocks give 16 bytes',
            Fix = "Read the last byte N, check that the last N bytes all have the value N, then remove them. Do not return the padding, and do not encode the result",
            Run = function(Test: Test)
                Bytes.Equal(
                    Test,
                    Decrypt(Test, "3dbL59a+gemmDOZk15LVKA==", Crypt.IV),
                    "test",
                    "the decrypted text of 4 bytes",
                    Causes
                )
                Test:Equal(
                    Decrypt(Test, "r3mC9nj0mL4FPw7Aa8VHyvgdq5Ai8QCZkc31oCqGSl0=", Crypt.IV),
                    "0123456789abcdef",
                    "the decrypted text of 16 bytes"
                )
            end,
        },
        {
            Name = "returns the bytes after a zero byte (computed AES-256 CBC vector)",
            Level = "Core",
            Expect = "the result is the three bytes a, 0, b",
            Fix = "Push the result with lua_pushlstring and its length. lua_pushstring stops at the first zero byte",
            Run = function(Test: Test)
                Bytes.Equal(
                    Test,
                    Decrypt(Test, "x4iEgvanjppyw9fIgc5xeA==", Crypt.IV),
                    "a\0b",
                    "the decrypted text",
                    Causes
                )
            end,
        },
        {
            Name = "gives back the text of crypt.encrypt",
            Level = "Core",
            Expect = "random bytes of the lengths 1, 15, 16, 17 and 100 come back without a change",
            Fix = "Use the same key decoding, the same default values and the same padding in crypt.encrypt and crypt.decrypt",
            Run = function(Test: Test)
                local Encrypt = Test:Need("crypt.encrypt")

                for _, Length: number in { 1, 15, 16, 17, 100 } do
                    local Text: string = Bytes.Noise(Length)
                    local Cipher: string, IV = Crypt.Encrypt(Test, Encrypt, Text, Crypt.Key, Crypt.IV)

                    Test:Equal(
                        Decrypt(Test, Cipher, IV),
                        Text,
                        `the text with the length {Length} after encryption and decryption`
                    )
                end
            end,
        },
        {
            Name = "does not give the text for a wrong key",
            Level = "Core",
            Expect = "another key raises an error or gives other bytes, and never the original text",
            Fix = "Use the key of this call. Do not keep the last key or the last plain text in a cache",
            Run = function(Test: Test)
                Test:Runs("crypt.decrypt with the correct key", Test.Target, Crypt.Modes.CBC.Text, Crypt.Key, Crypt.IV)

                local Success: boolean, Result =
                    Test:Try(Test.Target, Crypt.Modes.CBC.Text, Crypt.Tagged[1].Key, Crypt.IV)

                if Success then
                    Test:Differs(Result, Crypt.Plain, "the result with a wrong key")
                end
            end,
        },
        {
            Name = "the mode CBC gives the same text as no mode (NIST SP 800-38A F.2.6)",
            Level = "Strict",
            Expect = 'a call with "CBC" as argument 4 decrypts the published CBC ciphertext',
            Fix = 'Read argument 4 with luaL_optstring and the default "CBC", as crypt.encrypt does',
            Run = function(Test: Test)
                CheckMode(Test, "CBC")
            end,
        },
        {
            Name = "accepts the six modes of UNC",
            Level = "Strict",
            Expect = "CBC, ECB, CTR, CFB, OFB and GCM give a result and no error",
            Fix = "Add the missing modes with the cipher classes of your library. A script must be able to read each text that crypt.encrypt makes, so support the same modes in both functions",
            Run = function(Test: Test)
                Crypt.CheckModes(Test, "Text")
            end,
        },
        {
            Name = "ECB reads the published text (NIST SP 800-38A F.1.6)",
            Level = "Strict",
            Expect = "the published ECB ciphertext gives the NIST plain text",
            Fix = "Read the mode from argument 4, decrypt each block alone, and remove the PKCS#7 padding. ECB does not use the IV",
            Run = function(Test: Test)
                CheckMode(Test, "ECB")
            end,
        },
        {
            Name = "CTR reads the published text (NIST SP 800-38A F.5.6)",
            Level = "Strict",
            Expect = "the published CTR ciphertext gives the NIST plain text",
            Fix = "Run the AES encryption, not the AES decryption, on the counter blocks, and XOR the result with the data. Do not look for padding",
            Run = function(Test: Test)
                CheckMode(Test, "CTR")
            end,
        },
        {
            Name = "OFB reads the published text (NIST SP 800-38A F.4.6)",
            Level = "Strict",
            Expect = "the published OFB ciphertext gives the NIST plain text",
            Fix = "Make the same key stream as in the encryption, with the AES encryption, and XOR it with the data. Do not look for padding",
            Run = function(Test: Test)
                CheckMode(Test, "OFB")
            end,
        },
        {
            Name = "CFB reads the published text (NIST SP 800-38A F.3.18, or F.3.12 with 8 bits)",
            Level = "Strict",
            Expect = "the published CFB128 ciphertext gives the NIST plain text. An executor with CFB8 can read the CFB8 ciphertext instead",
            Fix = "Feed the ciphertext back into AES, not the plain text. If only the first 16 bytes are correct, the feedback is wrong",
            Run = function(Test: Test)
                local Success: boolean, Result = Test:Try(Test.Target, Crypt.NarrowCFB, Crypt.Key, Crypt.IV, "CFB")

                if Success and Result == Crypt.First then
                    Test:Note("this executor uses CFB8. Most executors use CFB128, so it cannot read their text")
                    return
                end

                CheckMode(Test, "CFB")
            end,
        },
        {
            Name = "reads GCM messages with a valid tag (NIST CAVP gcmEncryptExtIV256)",
            Level = "Strict",
            Expect = "four NIST messages of 0, 13, 16 and 51 bytes give their plain text",
            Fix = "Take the last 16 bytes of the decoded data as the tag, and decrypt only the bytes before it",
            Run = function(Test: Test)
                Crypt.NeedMode(Test, "Text", "GCM")

                for _, v: Crypt.Vector in Crypt.Tagged do
                    local Result: string = Crypt.Decrypt(Test, Test.Target, v.Text, v.Key, v.IV, "GCM")

                    Test:Equal(Result, v.Plain, `the plain text of a message of {#v.Plain} bytes`)
                end
            end,
        },
        {
            Name = "refuses a changed GCM message (NIST CAVP row with one changed bit)",
            Level = "Strict",
            Expect = "a changed tag and a changed ciphertext both raise an error or give nil, and no text comes back",
            Fix = "Compare the tag before you return the text, and raise an error if it differs. In OpenSSL check the result of EVP_DecryptFinal_ex, and in Crypto++ catch HashVerificationFailed",
            Run = function(Test: Test)
                Crypt.NeedMode(Test, "Text", "GCM")

                local Row: Crypt.Vector = Crypt.Tagged[3]

                Test:GivesNone(
                    "crypt.decrypt with a changed tag",
                    Test.Target,
                    "+kNiGJZh0WP81qVti/BAWtY2rBu+3VzD7nJ9wqtKlIg=",
                    Row.Key,
                    Row.IV,
                    "GCM"
                )
                Test:GivesNone(
                    "crypt.decrypt with a changed ciphertext",
                    Test.Target,
                    "+0NiGJZh0WP81qVti/BAWtY2rBu+3VzD7nJ9wqtKlIk=",
                    Row.Key,
                    Row.IV,
                    "GCM"
                )
            end,
        },
        {
            Name = "refuses data that is not whole blocks",
            Level = "Strict",
            Expect = "15 bytes in CBC mode raise an error or give nil",
            Fix = "Check that the decoded length is a multiple of 16 before you decrypt. Without this check the cipher reads after the end of the buffer",
            Run = function(Test: Test)
                Test:GivesNone("crypt.decrypt of 15 bytes", Test.Target, "3dbL59a+gemmDOZk15LV", Crypt.Key, Crypt.IV)
            end,
        },
        {
            Name = "refuses a short key",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a key of 5 bytes raises an error or gives nil",
            Fix = "Check that the decoded key has 32 bytes before you give it to AES. Without this check the cipher reads past the end of the key",
            Run = function(Test: Test)
                Test:GivesNone(
                    "crypt.decrypt with a key of 5 bytes",
                    Test.Target,
                    "3dbL59a+gemmDOZk15LVkQ==",
                    "YWJjZGU=",
                    Crypt.IV
                )
            end,
        },
        {
            Name = "refuses bad padding (computed AES-256 CBC blocks)",
            Level = "Strict",
            Expect = "a block that ends with a zero byte, and a block that ends with the bytes 3 and 2, raise an error or give nil",
            Fix = "The last byte must be from 1 to 16, and each padding byte must have this value. Raise an error with luaL_error, and catch the C++ exception of the library first",
            Run = function(Test: Test)
                Test:GivesNone(
                    "crypt.decrypt of a block of 16 zero bytes",
                    Test.Target,
                    "t786XfQ5id2X8PqX684vSg==",
                    Crypt.Key,
                    Crypt.IV
                )
                Test:GivesNone(
                    "crypt.decrypt of a block that ends with the bytes 3 and 2",
                    Test.Target,
                    "vg1pfh/l3wy1MRe2FAlVzg==",
                    Crypt.Key,
                    Crypt.IV
                )
            end,
        },
        {
            Name = "keeps zero bytes at the end of the text",
            Level = "Strict",
            Expect = "a text that ends with two zero bytes comes back with both of them",
            Fix = "Remove only the PKCS#7 padding. Code that removes all zero bytes at the end destroys binary data",
            Run = function(Test: Test)
                local Cipher: string, IV =
                    Crypt.Encrypt(Test, Test:Need("crypt.encrypt"), "data\0\0", Crypt.Key, Crypt.IV)

                Test:Equal(Decrypt(Test, Cipher, IV), "data\0\0", "the decrypted text")
            end,
        },
    },
}

return Definition
