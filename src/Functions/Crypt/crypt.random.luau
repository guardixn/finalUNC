local Bytes = require("@finalUNC/Support/Files/Bytes")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"crypt.random">

local Definition: Types.Definition = {
    Name = "crypt.random",
    Category = "Crypt",
    Tier = "Extended",
    Aliases = { "syn.crypt.random" },
    Purpose = "Returns a random string of the given length, with no text encoding",
    Signature = "crypt.random(Length: number): string",
    Cases = {
        {
            Name = "returns the requested number of bytes",
            Level = "Core",
            Expect = "the lengths 1, 16, 33 and 512 give strings of exactly that length",
            Fix = "Return the raw buffer with lua_pushlstring(L, Buffer, Length). A longer result means that the bytes were encoded as Base64 or hexadecimal",
            Run = function(Test: Test)
                for _, Length: number in { 1, 16, 33, 512 } do
                    local Result = Test:Runs(`crypt.random({Length})`, Test.Target, Length)

                    Test:Type(Result, "string", `the result of crypt.random({Length})`)
                    Test:Equal(#Result, Length, `the length of crypt.random({Length})`)
                end
            end,
        },
        {
            Name = "returns a new value on each call",
            Level = "Core",
            Expect = "32 calls in a row give 32 different strings of 16 bytes",
            Fix = "Call BCryptGenRandom with BCRYPT_USE_SYSTEM_PREFERRED_RNG for each call. A generator that is seeded with the time in each call repeats its output",
            Run = function(Test: Test)
                Bytes.CheckFresh(Test, "the result of crypt.random(16)", function(): string
                    return Test.Target(16)
                end)
            end,
        },
        {
            Name = "uses many byte values",
            Level = "Core",
            Expect = "512 random bytes have more than 32 different values",
            Fix = "Fill each byte from the secure generator. Hexadecimal digits have only 16 values, and a constant or a repeated pattern has less",
            Run = function(Test: Test)
                local Result = Test:Type(Test:Runs("crypt.random(512)", Test.Target, 512), "string", "the result")
                local Count: number = Bytes.CountKinds(Result)

                if Count <= 32 then
                    Test:Fail(
                        "the number of different byte values in 512 random bytes",
                        "more than 32",
                        tostring(Count)
                    )
                end
            end,
        },
        {
            Name = "keeps the length when a random byte is zero",
            Level = "Strict",
            Expect = "20 calls with a length of 512 each give exactly 512 bytes",
            Fix = "Do not use lua_pushstring or strlen on random bytes. About 86 percent of all 512-byte results have a zero byte, and the string ends there",
            Run = function(Test: Test)
                for _ = 1, 20 do
                    local Result = Test:Type(Test:Runs("crypt.random(512)", Test.Target, 512), "string", "the result")

                    Test:Equal(#Result, 512, "the length of a result with 512 random bytes")
                end
            end,
        },
        {
            Name = "refuses a negative length",
            Level = "Strict",
            Expect = "crypt.random(-1) raises an error",
            Fix = "Check the range of the number before you cast it to size_t. The value -1 becomes the largest size_t, and the allocation fails or the client crashes",
            Run = function(Test: Test)
                Test:Rejects("crypt.random(-1)", Test.Target, -1)
            end,
        },
        {
            Name = "gives an empty string for zero, or refuses it",
            Level = "Strict",
            Expect = "crypt.random(0) gives an empty string or raises an error",
            Fix = 'Do not treat 0 as "no length given". A default length is a surprise for a script that calculates the length',
            Run = function(Test: Test)
                local Success: boolean, Result = Test:Try(Test.Target, 0)

                if Success then
                    Test:Equal(Result, "", "the result of crypt.random(0)")
                end
            end,
        },
    },
}

return Definition
