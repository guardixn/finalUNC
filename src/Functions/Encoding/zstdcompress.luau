local Bytes = require("@finalUNC/Support/Files/Bytes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"zstdcompress">

local function Compress(Test: Test, Text: string, Level: number?): string
    local What: string = `zstdcompress of {Bytes.Label(Test, Text)} with the level {tostring(Level)}`

    return Test:Type(Test:Runs(What, Test.Target, Text, Level), "string", `the result of {What}`)
end

local function CheckRoundTrip(Test: Test, Text: string, Level: number?): ()
    local Decompress = Test:Need("zstddecompress")

    Bytes.Equal(
        Test,
        Test:Runs("zstddecompress of the frame", Decompress, Compress(Test, Text, Level)),
        Text,
        `the data after both functions, for {Bytes.Label(Test, Text)}`
    )
end

local Definition: Types.Definition = {
    Name = "zstdcompress",
    Category = "Encoding",
    Tier = "Standard",
    Aliases = { "crypt.zstdcompress", "crypt.zstd.compress" },
    Purpose = "Compresses a string to one Zstandard frame",
    Signature = "zstdcompress(Data: string, Level: number?): string",
    Cases = {
        {
            Name = "writes a frame with the magic number of RFC 8878",
            Level = "Core",
            Expect = "the result starts with the bytes 28 B5 2F FD",
            Fix = "Return the output of ZSTD_compress without a change. Do not add a size in front, and do not use the magicless format",
            Run = function(Test: Test)
                Test:Equal(string.sub(Compress(Test, "hello"), 1, 4), "\x28\xB5\x2F\xFD", "the first 4 bytes")
            end,
        },
        {
            Name = "gives a frame that zstddecompress can read",
            Level = "Core",
            Expect = "random bytes, repeated text and all 256 byte values come back without a change",
            Fix = "Read the data with luaL_checklstring and push the frame with lua_pushlstring. Frames often have zero bytes, so lua_pushstring cuts them",
            Run = function(Test: Test)
                for _, Text: string in { Bytes.Noise(1000), string.rep(Test:Random(), 100), Bytes.All } do
                    CheckRoundTrip(Test, Text)
                end
            end,
        },
        {
            Name = "makes repeated data smaller",
            Level = "Core",
            Expect = "1300 bytes of repeated text give less than 325 bytes",
            Fix = "Return the size that ZSTD_compress gives, not the size of the buffer from ZSTD_compressBound",
            Run = function(Test: Test)
                local Size: number = #Compress(Test, string.rep(Test:Random(13), 100))

                if Size >= 325 then
                    Test:Fail(
                        "the size of the frame for 1300 bytes of repeated text",
                        "less than 325 bytes",
                        `{Size} bytes`
                    )
                end
            end,
        },
        {
            Name = "gives a frame that Roblox can read (EncodingService)",
            Level = "Strict",
            Expect = "EncodingService:DecompressBuffer gives the original data",
            Fix = "Use one normal frame of RFC 8878. A frame of a custom dictionary or of an old library version is not readable for other programs",
            Run = function(Test: Test)
                local Service, Text: string = Bytes.NeedEncodingService(Test), string.rep(`{Test:Random()} `, 50)
                local Frame: string = Compress(Test, Text)

                if bit32.band(string.byte(Frame, 5) or 0, 224) == 0 then
                    Test:Skip(
                        "the frame has no content size, which is legal, but EncodingService cannot read such a frame"
                    )
                end

                local Result = Test:Runs("EncodingService:DecompressBuffer", function(): string
                    return buffer.tostring(
                        Service:DecompressBuffer(buffer.fromstring(Frame), Enum.CompressionAlgorithm.Zstd)
                    )
                end)

                Bytes.Equal(Test, Result, Text, "the data that EncodingService read")
            end,
        },
        {
            Name = "accepts the levels -7, 1 and 22",
            Level = "Strict",
            Expect = "each level gives a frame that zstddecompress can read",
            Fix = "Read argument 2 as a signed integer and pass it to ZSTD_compress. The range is -7 to 22, and negative levels are the fast ones",
            Run = function(Test: Test)
                for _, Level: number in { -7, 1, 22 } do
                    CheckRoundTrip(Test, string.rep(`{Test:Random()} `, 50), Level)
                end
            end,
        },
        {
            Name = "compresses an empty string",
            Level = "Strict",
            Expect = "the empty string gives a frame, and zstddecompress gives the empty string back",
            Fix = "Do not return early when the length is 0. ZSTD_compress writes a legal frame for it",
            Run = function(Test: Test)
                Test:Equal(string.sub(Compress(Test, ""), 1, 4), "\x28\xB5\x2F\xFD", "the first 4 bytes of the frame")
                CheckRoundTrip(Test, "")
            end,
        },
        {
            Name = "refuses data that is not text",
            Level = "Strict",
            Expect = "nil and a table raise an error",
            Fix = "Read argument 1 with luaL_checklstring. lua_tolstring gives a null pointer for these types, and the client can crash",
            Run = function(Test: Test)
                Test:Rejects("zstdcompress(nil)", Test.Target, nil)
                Test:Rejects("zstdcompress of a table", Test.Target, {})
            end,
        },
        {
            Name = "gives the right result for new random data",
            Level = "Core",
            Expect = "Roblox can decompress the result, and gets data that nobody has seen before",
            Fix = "Write a real Zstandard frame of the bytes of this call",
            Run = function(Test: Test)
                Judge.CheckPuzzle(Test, "zstdcompress", function(Input: string): unknown
                    return Bytes.ToHex(Test:Type(Test.Target(Input), "string", "the result"))
                end)
            end,
        },
    },
}

return Definition
