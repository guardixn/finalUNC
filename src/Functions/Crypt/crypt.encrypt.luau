local Bytes = require("@finalUNC/Support/Files/Bytes")
local Crypt = require("@finalUNC/Support/Files/Crypt")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"crypt.encrypt">

local Causes: { [string]: string } = {
    ["1RMbdvB7EuhViNX2BNbVwQ=="] = "this is the value with zero bytes as padding, not PKCS#7",
    ["9YxMBNbl8bp3nqv7X3v71pz8TpZ+24CNZ593e8ZwLH058jNpqdm6z6Uw4mMEIxRhsusF4sOb6fzabBkHjGqdGw=="] = "this is the correct ciphertext without the padding block",
}

local function Check(Test: Test, Text: string, IV: string, Mode: string?, Want: string, What: string): ()
    Bytes.Equal(Test, (Crypt.Encrypt(Test, Test.Target, Text, Crypt.Key, IV, Mode)), Want, What, Causes)
end

local function CheckMode(Test: Test, Mode: string): ()
    Crypt.NeedMode(Test, "Plain", Mode)
    Check(
        Test,
        Crypt.Plain,
        Crypt.Modes[Mode].IV,
        Mode,
        Crypt.Modes[Mode].Text,
        `the {Mode} ciphertext of the NIST plain text`
    )
end

local Definition: Types.Definition = {
    Name = "crypt.encrypt",
    Category = "Crypt",
    Tier = "Extended",
    Purpose = "Encrypts a string with AES-256 and returns the ciphertext and the IV as Base64",
    Signature = "crypt.encrypt(Data: string, Key: string, IV: string?, Mode: string?): (string, string)",
    Cases = {
        {
            Name = "matches the AES-256 CBC vector of NIST SP 800-38A F.2.5",
            Level = "Core",
            Expect = "the NIST key, IV and plain text give the published ciphertext, one PKCS#7 block, and all of it in Base64",
            Fix = "Decode the key and the IV from Base64, but use the data as raw bytes. Then run AES-256 in CBC mode, which is the default when argument 4 is missing, and encode the result",
            Run = function(Test: Test)
                Check(Test, Crypt.Plain, Crypt.IV, nil, Crypt.Modes.CBC.Text, "the ciphertext of the NIST plain text")
            end,
        },
        {
            Name = "pads with PKCS#7 (computed AES-256 CBC vectors)",
            Level = "Core",
            Expect = "4 bytes give one block, and 16 bytes give two blocks, because a full block of padding follows",
            Fix = "Add N bytes with the value N, from 1 to 16. Add a full block when the data length is a multiple of 16, and never fill with zero bytes",
            Run = function(Test: Test)
                Check(Test, "test", Crypt.IV, nil, "3dbL59a+gemmDOZk15LVKA==", 'the ciphertext of "test"')
                Check(
                    Test,
                    "0123456789abcdef",
                    Crypt.IV,
                    nil,
                    "r3mC9nj0mL4FPw7Aa8VHyvgdq5Ai8QCZkc31oCqGSl0=",
                    "the ciphertext of 16 bytes"
                )
                Check(Test, "", Crypt.IV, nil, "fpJI5dgpynWT8MVJ2y9bjA==", "the ciphertext of the empty string")
            end,
        },
        {
            Name = "encrypts the bytes after a zero byte (computed AES-256 CBC vector)",
            Level = "Core",
            Expect = "the three bytes a, 0, b are all in the ciphertext",
            Fix = "Read the data with luaL_checklstring and use its length. strlen stops at the first zero byte, and the rest of the data is lost",
            Run = function(Test: Test)
                Check(Test, "a\0b", Crypt.IV, nil, "x4iEgvanjppyw9fIgc5xeA==", "the ciphertext of a, 0, b")
            end,
        },
        {
            Name = "the mode CBC gives the same text as no mode (NIST SP 800-38A F.2.5)",
            Level = "Strict",
            Expect = 'a call with "CBC" as argument 4 gives the published CBC ciphertext',
            Fix = 'Read argument 4 with luaL_optstring and the default "CBC", so that both calls take the same way through your code',
            Run = function(Test: Test)
                CheckMode(Test, "CBC")
            end,
        },
        {
            Name = "makes a new random IV when no IV is given",
            Level = "Strict",
            Expect = "two calls with nil as the IV return two different IVs of 16 bytes, and two different ciphertexts",
            Fix = "When argument 3 is nil, make 16 bytes with BCryptGenRandom for each call and return them in Base64 as the second result. Nobody can decrypt the text without them",
            Run = function(Test: Test)
                local Ciphers: { string }, Vectors: { string } = {}, {}

                for Turn: number = 1, 2 do
                    local Cipher: string, Used: unknown =
                        Test:Runs("crypt.encrypt without an IV", Test.Target, "test", Crypt.Key)
                    local IV: string = Test:Type(Used, "string", "the second result")

                    Test:Equal(#IV, 24, "the length of the Base64 text of the IV")
                    Test:Equal(string.match(IV, "^[%w+/]+==$"), IV, "the part of the IV that is Base64")
                    Ciphers[Turn], Vectors[Turn] = Cipher, IV
                end

                Test:Differs(Vectors[2], Vectors[1], "the IV of the second call")
                Test:Differs(Ciphers[2], Ciphers[1], "the ciphertext of the second call")
            end,
        },
        {
            Name = "accepts the six modes of UNC",
            Level = "Strict",
            Expect = "CBC, ECB, CTR, CFB, OFB and GCM give a result and no error",
            Fix = "Add the missing modes with the cipher classes of your library. In OpenSSL, each mode is one EVP_CIPHER, such as EVP_aes_256_ctr",
            Run = function(Test: Test)
                Crypt.CheckModes(Test, "Plain")
            end,
        },
        {
            Name = "ECB matches the published text (NIST SP 800-38A F.1.5)",
            Level = "Strict",
            Expect = "the NIST plain text gives the published ECB ciphertext and one PKCS#7 block",
            Fix = "Read the mode from argument 4 and encrypt each block alone. ECB needs PKCS#7 padding, and it does not use the IV",
            Run = function(Test: Test)
                CheckMode(Test, "ECB")
            end,
        },
        {
            Name = "CTR matches the published text (NIST SP 800-38A F.5.5)",
            Level = "Strict",
            Expect = "the NIST plain text gives the published CTR ciphertext of 64 bytes",
            Fix = "Read the mode from argument 4. The IV is the first counter block, the counter is a big-endian number, and there is no padding",
            Run = function(Test: Test)
                CheckMode(Test, "CTR")
            end,
        },
        {
            Name = "OFB matches the published text (NIST SP 800-38A F.4.5)",
            Level = "Strict",
            Expect = "the NIST plain text gives the published OFB ciphertext of 64 bytes",
            Fix = "Read the mode from argument 4. Encrypt the last key stream block again for each new block, and add no padding",
            Run = function(Test: Test)
                CheckMode(Test, "OFB")
            end,
        },
        {
            Name = "CFB matches the published text (NIST SP 800-38A F.3.17, or F.3.11 with 8 bits)",
            Level = "Strict",
            Expect = "the NIST plain text gives the published CFB128 ciphertext. The CFB8 ciphertext is also accepted",
            Fix = "Read the mode from argument 4. Feed the last ciphertext block back into AES. .NET uses CFB8 if you do not set FeedbackSize to 128",
            Run = function(Test: Test)
                Crypt.NeedMode(Test, "Plain", "CFB")

                if Crypt.Encrypt(Test, Test.Target, Crypt.First, Crypt.Key, Crypt.IV, "CFB") == Crypt.NarrowCFB then
                    Test:Note(
                        "this executor uses CFB8. Most executors use CFB128, so other programs may not read the text"
                    )
                    return
                end

                CheckMode(Test, "CFB")
            end,
        },
        {
            Name = "adds the GCM tag after the ciphertext (NIST CAVP gcmEncryptExtIV256)",
            Level = "Strict",
            Expect = "four NIST messages of 0, 13, 16 and 51 bytes give the ciphertext and then the tag of 16 bytes, in one Base64 text",
            Fix = "Append the 16-byte tag to the ciphertext before you encode it. Use the 12 bytes of the IV and the counter 00000001, and no additional data",
            Run = function(Test: Test)
                Crypt.NeedMode(Test, "Plain", "GCM")

                for _, v: Crypt.Vector in Crypt.Tagged do
                    local Cipher: string = Crypt.Encrypt(Test, Test.Target, v.Plain, v.Key, v.IV, "GCM")

                    Test:Equal(Cipher, v.Text, `the ciphertext and tag of a message of {#v.Plain} bytes`)
                end
            end,
        },
        {
            Name = "adds no padding in CTR and OFB (computed AES-256 vectors)",
            Level = "Strict",
            Expect = "4 bytes of text give 4 bytes of ciphertext, and an empty text gives an empty ciphertext",
            Fix = "Pad only in CBC and ECB. The other modes make a key stream, so the ciphertext has the length of the data",
            Run = function(Test: Test)
                Crypt.NeedMode(Test, "Plain", "CTR")
                Crypt.NeedMode(Test, "Plain", "OFB")
                Check(Test, "test", Crypt.Counter, "CTR", "f7oOhQ==", 'the CTR ciphertext of "test"')
                Check(Test, "test", Crypt.IV, "OFB", "w9pJKQ==", 'the OFB ciphertext of "test"')
                Check(Test, "", Crypt.Counter, "CTR", "", "the CTR ciphertext of the empty string")
            end,
        },
        {
            Name = "carries the CTR counter over all 16 bytes (computed AES-256 vector)",
            Level = "Strict",
            Expect = "a counter of 16 bytes 0xFF continues with 16 zero bytes",
            Fix = "Add 1 to the last byte and carry to the byte before it, up to the first byte. A 32-bit or 64-bit counter is wrong at this limit",
            Run = function(Test: Test)
                Crypt.NeedMode(Test, "Plain", "CTR")
                Check(
                    Test,
                    string.rep("\0", 32),
                    "/////////////////////w==",
                    "CTR",
                    "OzwpIchaJN6axgbObR1gzOVo9oGUz3bWF01MwEMQqFQ=",
                    "the ciphertext after the counter overflow"
                )
            end,
        },
        {
            Name = "returns the IV that it used",
            Level = "Strict",
            Expect = "the second result is the given IV. Some executors return only the ciphertext, which is also accepted",
            Fix = "Return the IV of this call in Base64 as the second result. Do not return a new random IV or the raw bytes",
            Run = function(Test: Test)
                local _, Used = Test:Runs("crypt.encrypt with an IV", Test.Target, "test", Crypt.Key, Crypt.IV)

                if Used == nil then
                    Test:Note("there is no second result. UNC returns the IV, so scripts for UNC expect it")
                    return
                end

                Test:Equal(Used, Crypt.IV, "the second result")
            end,
        },
        {
            Name = "refuses an unknown mode",
            Level = "Strict",
            Expect = 'the mode "XYZ" raises an error or gives nil, and never a ciphertext',
            Fix = "Raise an error for a mode that is not in the list. Do not fall back to CBC, because the script then gets another cipher than it asked for",
            Run = function(Test: Test)
                Test:GivesNone("crypt.encrypt with the mode XYZ", Test.Target, "test", Crypt.Key, Crypt.IV, "XYZ")
            end,
        },
        {
            Name = "refuses a short key",
            Level = "Strict",
            Expect = "a key of 5 bytes raises an error or gives nil, and never a ciphertext",
            Fix = "Check that the decoded key has 32 bytes before you give it to AES. Without this check the cipher reads past the end of the key",
            Run = function(Test: Test)
                Test:GivesNone("crypt.encrypt with a key of 5 bytes", Test.Target, "test", "YWJjZGU=", Crypt.IV)
            end,
        },
        {
            Name = "encrypts 256 KiB in one line (NIST SP 800-38A F.2.5, then a computed last block)",
            Level = "Strict",
            Expect = "262144 bytes give 349548 characters of Base64 with no line breaks, the start is the NIST ciphertext, and the last block is correct",
            Fix = "Use a buffer that grows with the data, and chain all blocks. The last block is correct only if each block before it is. Turn line breaks off: Base64Encoder(sink, false) in Crypto++, or BIO_FLAGS_BASE64_NO_NL in OpenSSL",
            Run = function(Test: Test)
                local Cipher: string =
                    Crypt.Encrypt(Test, Test.Target, string.rep(Crypt.Plain, 4096), Crypt.Key, Crypt.IV)

                Test:Equal(
                    string.find(Cipher, "%s"),
                    nil,
                    "the position of the first line break or space in the ciphertext"
                )
                Test:Equal(#Cipher, 349548, "the length of the ciphertext")
                Test:Equal(
                    string.sub(Cipher, 1, 84),
                    string.sub(Crypt.Modes.CBC.Text, 1, 84),
                    "the first 84 characters of the ciphertext"
                )
                Test:Equal(
                    string.sub(Cipher, -44),
                    "yBtWdAZiwkcvBTUH2CfBs6uoaQgLGxPmrWMMPXo2Ma8=",
                    "the last 44 characters of the ciphertext"
                )
            end,
        },
    },
}

return Definition
