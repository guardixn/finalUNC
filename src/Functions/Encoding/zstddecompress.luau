local Bytes = require("@finalUNC/Support/Files/Bytes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"zstddecompress">

local Fox: string = string.rep("The quick brown fox jumps over the lazy dog. ", 3)
local Jugs: string = string.rep("Pack my box with five dozen liquor jugs. ", 3)
local Rest: string =
    "How vexingly quick daft zebras jump! Sphinx of black quartz, judge my vow. Jackdaws love my big sphinx of quartz. The five boxing wizards jump quickly."

local Packed: string = Bytes.FromHex(table.concat({
    "28b52ffd609900650500824a201c7027d501244912f2218bdabf6627f75b30c94031fdf05d600155e705834c65e964f826ec87c9eb7406b51884",
    "0a7c80fdf614571c60b6a5ee48e4a61f15a302c1074c17d9f966b4c87414c77d871dc08e2bbeda1d9cae7676f93e36478de163934bc20d42073e",
    "9c2e9753d317b5af7d7d5620b8e2b1cd15ec456e10ec8e2f2a080e00051bc08d317a048eed86d21a80d5005e959e730befed739929886d3e6cdc",
    "f4606a7a3d38a932",
}))

local function Check(Test: Test, Frame: string, Want: string, What: string): ()
    Bytes.Equal(Test, Test:Runs(`zstddecompress of {What}`, Test.Target, Frame), Want, `the data of {What}`)
end

local Definition: Types.Definition = {
    Name = "zstddecompress",
    Category = "Encoding",
    Tier = "Standard",
    Aliases = { "crypt.zstddecompress", "crypt.zstd.decompress" },
    Purpose = "Decompresses one Zstandard frame to the original data",
    Signature = "zstddecompress(Data: string): string",
    Cases = {
        {
            Name = "reads a raw block and an RLE block (RFC 8878 section 3.1.1.2)",
            Level = "Core",
            Expect = 'two frames made by hand give "hello" and 20 letters a',
            Fix = "Give the whole frame to ZSTD_decompress. The frame has a magic number, a header and blocks, and there is no size in front of it",
            Run = function(Test: Test)
                Check(Test, "\x28\xB5\x2F\xFD\x20\5\x29\0\0hello", "hello", "a raw block")
                Check(Test, "\x28\xB5\x2F\xFD\x20\x14\xA3\0\0a", string.rep("a", 20), "an RLE block")
            end,
        },
        {
            Name = "reads a compressed block (computed with libzstd, RFC 8878)",
            Level = "Core",
            Expect = "a frame of 182 bytes from libzstd gives the original 409 bytes of text",
            Fix = "Use ZSTD_decompress of a current library. This block has Huffman literals and FSE sequences, so a decoder that knows only simple blocks fails",
            Run = function(Test: Test)
                Check(Test, Packed, `{Fox}{Jugs}{Rest}`, "a compressed block")
            end,
        },
        {
            Name = "gives back the data of zstdcompress",
            Level = "Core",
            Expect = "random bytes, repeated text and all 256 byte values come back without a change",
            Fix = "Read the output size with ZSTD_getFrameContentSize, and push the result with lua_pushlstring and the size that ZSTD_decompress returns",
            Run = function(Test: Test)
                local Compress = Test:Need("zstdcompress")

                for _, Text: string in { Bytes.Noise(1000), string.rep(Test:Random(), 100), Bytes.All } do
                    Check(
                        Test,
                        Test:Runs("zstdcompress", Compress, Text),
                        Text,
                        `the frame for {Bytes.Label(Test, Text)}`
                    )
                end
            end,
        },
        {
            Name = "reads a frame with no data (RFC 8878)",
            Level = "Strict",
            Expect = "a frame with a content size of 0 gives an empty string",
            Fix = "A content size of 0 is legal and is not an error. The error values of ZSTD_getFrameContentSize are -1 and -2",
            Run = function(Test: Test)
                Check(Test, "\x28\xB5\x2F\xFD\x20\0\1\0\0", "", "a frame with no data")
            end,
        },
        {
            Name = "reads a frame with a checksum (RFC 8878 section 3.1.1)",
            Level = "Strict",
            Expect = 'a frame that ends with the correct checksum of 4 bytes gives "hello"',
            Fix = "Give the full frame to ZSTD_decompress, which reads and compares the checksum itself. The zstd program adds a checksum to each file by default",
            Run = function(Test: Test)
                Check(Test, "\x28\xB5\x2F\xFD\x24\5\x29\0\0hello\xA3\x6D\x9F\x88", "hello", "a frame with a checksum")
            end,
        },
        {
            Name = "refuses a frame with a wrong checksum (RFC 8878 section 3.1.1)",
            Level = "Strict",
            Expect = "the same frame with one other bit in the checksum raises an error or gives nil",
            Fix = "Check the result with ZSTD_isError. ZSTD_decompress finds the wrong checksum itself, but the output buffer already has the data at that moment",
            Run = function(Test: Test)
                Test:GivesNone(
                    "zstddecompress of a frame with a wrong checksum",
                    Test.Target,
                    "\x28\xB5\x2F\xFD\x24\5\x29\0\0hello\xA3\x6D\x9F\x89"
                )
            end,
        },
        {
            Name = "decompresses 41 bytes to 1 MiB (RFC 8878, eight RLE blocks)",
            Level = "Strict",
            Expect = "eight RLE blocks of 128 KiB give 1048576 letters a",
            Fix = "Take the output size from the frame header, or use the streaming functions. Do not guess it from the input size",
            Run = function(Test: Test)
                local Blocks: string = `{string.rep("\2\0\x10a", 7)}\3\0\x10a`

                Check(Test, `\x28\xB5\x2F\xFD\xA0\0\0\x10\0{Blocks}`, string.rep("a", 1048576), "eight RLE blocks")
            end,
        },
        {
            Name = "reads a frame that Roblox made (EncodingService)",
            Level = "Strict",
            Expect = "the output of EncodingService:CompressBuffer gives the original data",
            Fix = "Support all frame header variants of RFC 8878: a content size of 1, 2, 4 or 8 bytes, with or without a window descriptor and a checksum",
            Run = function(Test: Test)
                local Service, Text: string = Bytes.NeedEncodingService(Test), string.rep(`{Test:Random()} `, 50)
                local Frame = Test:Runs("EncodingService:CompressBuffer", function(): string
                    return buffer.tostring(
                        Service:CompressBuffer(buffer.fromstring(Text), Enum.CompressionAlgorithm.Zstd)
                    )
                end)

                Check(Test, Frame, Text, "a frame of EncodingService")
            end,
        },
        {
            Name = "refuses data that is not a Zstandard frame",
            Level = "Strict",
            Expect = "a wrong magic number and plain text raise an error or give nil",
            Fix = "Check each result with ZSTD_isError and raise an error with luaL_error. The error code is a huge number, and it is not a length",
            Run = function(Test: Test)
                Test:GivesNone(
                    "zstddecompress of a frame with a wrong magic number",
                    Test.Target,
                    "\x28\xB5\x2F\xFC\x20\5\x29\0\0hello"
                )
                Test:GivesNone("zstddecompress of plain text", Test.Target, "hello")
            end,
        },
        {
            Name = "refuses a frame that ends too early",
            Level = "Strict",
            Expect = "a raw block without its last byte raises an error or gives nil, and never a cut text",
            Fix = "Check the result of ZSTD_decompress with ZSTD_isError. With ZSTD_decompressStream, a result that is not 0 at the end of the input means that data is missing",
            Run = function(Test: Test)
                Test:GivesNone("zstddecompress of a cut frame", Test.Target, "\x28\xB5\x2F\xFD\x20\5\x29\0\0hell")
            end,
        },
        {
            Name = "gives the right result for new random data",
            Level = "Core",
            Expect = "a frame of data that nobody has seen before gives this data",
            Fix = "Decompress the frame of this call with ZSTD_decompress",
            Run = function(Test: Test)
                Judge.CheckPuzzle(Test, "zstddecompress", function(Input: string): unknown
                    return Test.Target(Bytes.FromHex(Input))
                end)
            end,
        },
    },
}

return Definition
