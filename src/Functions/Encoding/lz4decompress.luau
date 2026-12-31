local Bytes = require("@finalUNC/Support/Files/Bytes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"lz4decompress">

type Damaged = {
    What: string,
    Block: string,
    Size: number,
}

local Run20: string = "\x1Aa\1\0\x50aaaaa"

local function Check(Test: Test, Block: string, Want: string, What: string): ()
    Bytes.Equal(Test, Test:Runs(`lz4decompress of {What}`, Test.Target, Block, #Want), Want, `the data of {What}`)
end

local function Refuse(Test: Test, List: { Damaged }): ()
    for _, v: Damaged in List do
        Test:GivesNone(`lz4decompress of {v.What}`, Test.Target, v.Block, v.Size)
    end
end

local Definition: Types.Definition = {
    Name = "lz4decompress",
    Category = "Encoding",
    Tier = "Standard",
    Aliases = { "crypt.lz4decompress", "crypt.lz4.decompress", "lz4.decompress", "lz4_decompress" },
    Purpose = "Decompresses one raw LZ4 block to the original data",
    Signature = "lz4decompress(Data: string, Size: number?): string",
    Cases = {
        {
            Name = "reads a block with only literals (LZ4 block format)",
            Level = "Core",
            Expect = 'the token 0x50 and 5 letters give "hello"',
            Fix = "Use LZ4_decompress_safe on the raw block. LZ4F_decompress wants a frame header, and some wrappers want the size in front",
            Run = function(Test: Test)
                Check(Test, "\x50hello", "hello", "a block with 5 literals")
            end,
        },
        {
            Name = "copies a match that does not overlap (LZ4 block format)",
            Level = "Core",
            Expect = "matches with the offsets 8 and 4 repeat earlier output",
            Fix = "Copy M + 4 bytes from the output position minus the offset. The offset has 2 bytes, with the low byte first",
            Run = function(Test: Test)
                Check(Test, "\x84abcdefgh\8\0\x50vwxyz", "abcdefghabcdefghvwxyz", "a match with offset 8")
                Check(Test, "\x40abcd\4\0\x80ijklmnop", "abcdabcdijklmnop", "a match of 4 bytes")
                Check(Test, "\x40abcd\4\0\1\2\0\x80ijklmnop", "abcdabcdcdcdcijklmnop", "two matches in a row")
            end,
        },
        {
            Name = "copies a match that overlaps its own output (LZ4 block format)",
            Level = "Core",
            Expect = "matches with the offsets 1, 2 and 3 repeat the last 1, 2 and 3 bytes",
            Fix = "Copy byte by byte from low to high addresses when the length is larger than the offset. memcpy and memmove give wrong bytes here",
            Run = function(Test: Test)
                Check(Test, Run20, string.rep("a", 20), "a match with offset 1")
                Check(Test, "\x26ab\2\0\x50vwxyz", "ababababababvwxyz", "a match with offset 2")
                Check(Test, "\x39abc\3\0\x50vwxyz", "abcabcabcabcabcavwxyz", "a match with offset 3")
            end,
        },
        {
            Name = "reads lengths with extra bytes (LZ4 block format)",
            Level = "Core",
            Expect = "runs of 14, 15, 269 and 270 literals and matches of 18, 19 and 274 bytes are complete",
            Fix = "When the 4-bit field is 15, add the next bytes until one byte is not 255. A field of 15 always has an extra byte, and this byte can be 0",
            Run = function(Test: Test)
                Check(Test, "\xE0ABCDEFGHIJKLMN", "ABCDEFGHIJKLMN", "14 literals")
                Check(Test, "\xF0\0ABCDEFGHIJKLMNO", "ABCDEFGHIJKLMNO", "15 literals")
                Check(Test, `\xF0\xFE{string.rep("x", 269)}`, string.rep("x", 269), "269 literals")
                Check(Test, `\xF0\xFF\0{string.rep("x", 270)}`, string.rep("x", 270), "270 literals")
                Check(Test, "\x1Ea\1\0\x50bbbbb", `{string.rep("a", 19)}bbbbb`, "a match of 18 bytes")
                Check(Test, "\x1Fa\1\0\0\x50bbbbb", `{string.rep("a", 20)}bbbbb`, "a match of 19 bytes")
                Check(Test, "\x1Fa\1\0\xFF\0\x50bbbbb", `{string.rep("a", 275)}bbbbb`, "a match of 274 bytes")
            end,
        },
        {
            Name = "gives back the data of lz4compress",
            Level = "Core",
            Expect = "random bytes, repeated text and all 256 byte values come back without a change",
            Fix = "Use the same format in both functions: one raw block, with no frame and no size in front",
            Run = function(Test: Test)
                local Compress = Test:Need("lz4compress")

                for _, Text: string in { Bytes.Noise(1000), string.rep(Test:Random(), 100), Bytes.All } do
                    Bytes.Equal(
                        Test,
                        Test:Runs(
                            "lz4decompress of the block",
                            Test.Target,
                            Test:Runs("lz4compress", Compress, Text),
                            #Text
                        ),
                        Text,
                        "the data after both functions"
                    )
                end
            end,
        },
        {
            Name = "reads the high byte of an offset (LZ4 block format)",
            Level = "Strict",
            Expect = "matches with the offsets 256 and 65535 copy the correct bytes",
            Fix = "Calculate the offset as Low + High * 256 from unsigned bytes. Keep the last 65535 bytes of the output available",
            Run = function(Test: Test)
                local Far: string = `\xF0{string.rep("\xFF", 256)}\xF0SEED{string.rep(".", 65531)}\xFF\xFF\x80ABCDEFGH`

                Check(
                    Test,
                    `\xF0\xF1{Bytes.All}\0\1\x80ABCDEFGH`,
                    `{Bytes.All}\0\1\2\3ABCDEFGH`,
                    "a match with offset 256"
                )
                Check(Test, Far, `SEED{string.rep(".", 65531)}SEEDABCDEFGH`, "a match with offset 65535")
            end,
        },
        {
            Name = "keeps zero bytes (LZ4 block format)",
            Level = "Strict",
            Expect = "a block with the bytes 0, 1, 0, 2, 0 gives all five bytes",
            Fix = "Push the result with lua_pushlstring and the number of written bytes. lua_pushstring gives an empty string here",
            Run = function(Test: Test)
                Check(Test, "\x50\0\1\0\2\0", "\0\1\0\2\0", "a block with zero bytes")
            end,
        },
        {
            Name = "decompresses 4 KiB to 1 MiB (LZ4 block format)",
            Level = "Strict",
            Expect = "one match of 1048570 bytes gives 1048576 zero bytes",
            Fix = "Allocate the output from the given size, not from the input size times 10. Use size_t for the match length",
            Run = function(Test: Test)
                Check(
                    Test,
                    `\x1F\0\1\0{string.rep("\xFF", 4111)}\xF6\x50\0\0\0\0\0`,
                    string.rep("\0", 1048576),
                    "a very long match"
                )
            end,
        },
        {
            Name = "adds nothing when the given size is too large",
            Level = "Strict",
            Expect = 'a block of 5 bytes with the size 100 gives "hello" or raises an error',
            Fix = "Push the number of bytes that LZ4_decompress_safe returns. If you push the whole buffer, the text ends with zero bytes or old memory",
            Run = function(Test: Test)
                local Success: boolean, Result = Test:Try(Test.Target, "\x50hello", 100)

                if not Success then
                    Test:Note(
                        "a size that is larger than the data raises an error, so this executor needs the exact size"
                    )
                    return
                end

                Test:Equal(Result, "hello", "the result with a size of 100")
            end,
        },
        {
            Name = "does not cut the data when the given size is too small",
            Level = "Strict",
            Expect = "a block of 20 bytes with the size 10 raises an error, gives nothing, or gives all 20 bytes",
            Fix = "Raise an error when LZ4_decompress_safe returns a negative number. Do not use LZ4_decompress_safe_partial, because the script cannot see that data is missing",
            Run = function(Test: Test)
                local Success: boolean, Result = Test:Try(Test.Target, Run20, 10)

                if Success and Result ~= nil and Result ~= "" then
                    Test:Equal(Result, string.rep("a", 20), "the result with a size of 10")
                end
            end,
        },
        {
            Name = "works without a size, or raises an error",
            Level = "Strict",
            Expect = "a call with only the block gives all 20 bytes or raises an error",
            Fix = "Grow the output buffer until the block fits when argument 2 is nil. sUNC documents only one argument, so never use 0 as the size without an error",
            Run = function(Test: Test)
                local Success: boolean, Result = Test:Try(Test.Target, Run20)

                if not Success then
                    Test:Note("this executor needs the size. sUNC documents lz4decompress with only one argument")
                    return
                end

                Test:Equal(Result, string.rep("a", 20), "the result without a size")
            end,
        },
        {
            Name = "refuses a block that ends too early (LZ4 block format)",
            Level = "Strict",
            Expect = "eight blocks with missing literals, length bytes or offset bytes raise an error or give nil",
            Fix = "Check the input position before each read. LZ4_decompress_safe does this and returns a negative number. LZ4_decompress_fast does not",
            Run = function(Test: Test)
                Refuse(Test, {
                    { What = "6 literals with 3 bytes", Block = "\x60abc", Size = 6 },
                    { What = "20 literals with 3 bytes", Block = "\xF0\5abc", Size = 20 },
                    { What = "a literal length without an end", Block = "\xF0\xFF\xFF\xFF", Size = 2000 },
                    { What = "a token without its length byte", Block = "\xF0", Size = 15 },
                    { What = "half of an offset", Block = "\x40abcd\4", Size = 64 },
                    { What = "a match length without an end", Block = "\x1Fa\1\0\xFF\xFF", Size = 5000 },
                    { What = "a block without its last byte", Block = "\x84abcdefgh\8\0\x50vwxy", Size = 64 },
                    { What = "a block with one more byte", Block = "\x60abcdef\0", Size = 64 },
                })
            end,
        },
        {
            Name = "refuses an offset before the start of the output (LZ4 block format)",
            Level = "Strict",
            Expect = "an offset that is larger than the output so far raises an error or gives nil",
            Fix = "Compare the offset with the number of bytes in the output before you copy. Without this check the result has bytes from other memory of the client",
            Run = function(Test: Test)
                Refuse(Test, {
                    { What = "offset 5 after 4 bytes", Block = "\x40abcd\5\0\x80ijklmnop", Size = 64 },
                    { What = "offset 1 with no output", Block = "\0\1\0\x50bbbbb", Size = 64 },
                })
            end,
        },
        {
            Name = "refuses the largest offset at the start (LZ4 block format)",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "an offset of 65535 after one byte raises an error or gives nil",
            Fix = "Do not use LZ4_decompress_fast. It trusts the block and reads 64 KiB before the buffer, which can crash the client",
            Run = function(Test: Test)
                Refuse(Test, {
                    { What = "offset 65535 after 1 byte", Block = "\x10a\xFF\xFF\x50bbbbb", Size = 64 },
                })
            end,
        },
        {
            Name = "refuses a frame and a size in front (LZ4 frame format)",
            Level = "Strict",
            Expect = "an LZ4 frame and a block with a 4-byte size in front raise an error or give nil",
            Fix = "Accept only the raw block. If the function guesses the format, some raw blocks are read in the wrong way",
            Run = function(Test: Test)
                Refuse(Test, {
                    { What = "a size and then a block", Block = "\5\0\0\0\x50hello", Size = 64 },
                    {
                        What = "an LZ4 frame",
                        Block = "\4\x22M\x18d@\xA7\x0C\0\0\x80hello, world\0\0\0\0\xD7\xFF\xA5O",
                        Size = 64,
                    },
                })
            end,
        },
        {
            Name = "gives the right result for new random data",
            Level = "Core",
            Expect = "a block of data that nobody has seen before, with a copy of 40 bytes in it, gives this data",
            Fix = "Decompress the block of this call with LZ4_decompress_safe",
            Run = function(Test: Test)
                Judge.CheckPuzzle(Test, "lz4decompress", function(Input: string): unknown
                    local Size: string?, Block: string? = string.match(Input, "^(%d+) (%x+)$")

                    return Test.Target(Bytes.FromHex(Block or ""), tonumber(Size))
                end)
            end,
        },
    },
}

return Definition
