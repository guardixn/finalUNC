local Bytes = require("@finalUNC/Support/Bytes")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"lz4compress">

local Sample: string = "Hello, world! Hello, world! Goodbye, world!"

local function ReadLength(Block: string, Position: number, Length: number): (number?, number)
    if Length < 15 then
        return Length, Position
    end

    while true do
        local Extra: number? = string.byte(Block, Position)

        if not Extra then
            return nil, Position
        end

        Position += 1
        Length += Extra

        if Extra ~= 255 then
            return Length, Position
        end
    end
end

local function JoinBytes(Output: { number }): string
    local Pieces: { string } = {}

    for Position: number = 1, #Output, 4096 do
        table.insert(Pieces, string.char(table.unpack(Output, Position, math.min(Position + 4095, #Output))))
    end

    return table.concat(Pieces)
end

local function Decompress(Block: string): (string?, number, number?)
    local Output: { number }, Position: number = {}, 1
    local LastMatch: number? = nil

    while true do
        local Token: number? = string.byte(Block, Position)

        if not Token then
            return nil, 0
        end

        local Literals: number?, Next: number = ReadLength(Block, Position + 1, bit32.rshift(Token, 4))

        if not Literals or Next + Literals - 1 > #Block then
            return nil, 0
        end

        for Current: number = Next, Next + Literals - 1 do
            table.insert(Output, (string.byte(Block, Current)))
        end

        Position = Next + Literals

        if Position > #Block then
            return JoinBytes(Output), Literals, LastMatch
        end

        local Low: number?, High: number? = string.byte(Block, Position, Position + 1)

        if not Low or not High then
            return nil, 0
        end

        local Offset: number = Low + High * 256
        local Copy: number?, After: number = ReadLength(Block, Position + 2, bit32.band(Token, 15))

        if not Copy or Offset == 0 or Offset > #Output then
            return nil, 0
        end

        LastMatch = #Output

        for _ = 1, Copy + 4 do
            table.insert(Output, Output[#Output - Offset + 1])
        end

        Position = After
    end
end

local function Compress(Test: Test, Text: string): string
    local What: string = `lz4compress of {Bytes.Label(Test, Text)}`

    return Test:Type(Test:Runs(What, Test.Target, Text), "string", `the result of {What}`)
end

local function CheckBlock(Test: Test, Text: string): ()
    local Result: string? = Decompress(Compress(Test, Text))

    if not Result then
        Test:Fail(
            `the block for {Bytes.Label(Test, Text)}`,
            "a block that follows the LZ4 block format",
            "a block with a wrong length or offset"
        )
    end

    Bytes.Equal(Test, Result, Text, `the data in the block for {Bytes.Label(Test, Text)}`)
end

local Definition: Types.Definition = {
    Name = "lz4compress",
    Category = "Encoding",
    Tier = "Standard",
    Aliases = { "crypt.lz4compress", "crypt.lz4.compress", "lz4.compress", "lz4_compress" },
    Purpose = "Compresses a string to one raw LZ4 block",
    Signature = "lz4compress(Data: string): string",
    Cases = {
        {
            Name = "writes a raw block (LZ4 block format, literals only)",
            Level = "Core",
            Expect = "5 and 12 bytes of text give one token byte and then the text, because short data has only one legal block",
            Fix = "Use LZ4_compress_default and return only the block. LZ4F_compressFrame adds a frame header, and some wrappers add the size in front",
            Run = function(Test: Test)
                Test:Equal(Compress(Test, "hello"), "\x50hello", 'the block for "hello"')
                Test:Equal(Compress(Test, "Hello, world"), "\xC0Hello, world", 'the block for "Hello, world"')
            end,
        },
        {
            Name = "gives a block that another decoder can read (LZ4 block format)",
            Level = "Core",
            Expect = "a decoder inside finalUNC gets the original data from repeated text, random bytes, the sUNC sample and all 256 byte values",
            Fix = "Return exactly the number of bytes that the compressor reports, with lua_pushlstring. Each match needs a 2-byte offset with the low byte first",
            Run = function(Test: Test)
                CheckBlock(Test, string.rep(Test:Random(14), 154))
                CheckBlock(Test, Bytes.Noise(300))
                CheckBlock(Test, Sample)
                CheckBlock(Test, Bytes.All)
            end,
        },
        {
            Name = "makes repeated data smaller",
            Level = "Core",
            Expect = "1600 bytes of repeated text give less than 400 bytes",
            Fix = "Search for matches with a hash table of 4-byte sequences. Return the written size, not the size of the buffer from LZ4_compressBound",
            Run = function(Test: Test)
                local Size: number = #Compress(Test, string.rep(Test:Random(8), 200))

                if Size >= 400 then
                    Test:Fail(
                        "the size of the block for 1600 bytes of repeated text",
                        "less than 400 bytes",
                        `{Size} bytes`
                    )
                end
            end,
        },
        {
            Name = "keeps zero bytes",
            Level = "Strict",
            Expect = "100 zero bytes and the text a, 0, b are complete in the block",
            Fix = "Read the data with luaL_checklstring and push the block with lua_pushlstring. A short offset has a zero byte, so lua_pushstring cuts the block",
            Run = function(Test: Test)
                CheckBlock(Test, string.rep("\0", 100))
                CheckBlock(Test, "a\0b")
            end,
        },
        {
            Name = "stays in the size limit for data without repeats (LZ4_compressBound)",
            Level = "Strict",
            Expect = "the 256 different byte values give at most 273 bytes",
            Fix = "Return the number that LZ4_compress_default gives, not the size of the buffer. The limit is Length + Length / 255 + 16",
            Run = function(Test: Test)
                local Size: number = #Compress(Test, Bytes.All)

                if Size > 273 then
                    Test:Fail("the size of the block for 256 different bytes", "273 bytes or less", `{Size} bytes`)
                end
            end,
        },
        {
            Name = "follows the end rules of the LZ4 block format",
            Level = "Strict",
            Expect = "the last 5 bytes are literals, and the last match starts 12 or more bytes before the end of the data",
            Fix = "Stop the search for matches 12 bytes before the end, and end each match 5 bytes before the end. The fast decoders of liblz4 refuse other blocks",
            Run = function(Test: Test)
                for _, Text: string in { string.rep("a", 100), string.rep("abcdefgh", 40), Sample } do
                    local Result: string?, Literals: number, Match: number? = Decompress(Compress(Test, Text))

                    Bytes.Equal(Test, Result, Text, `the data in the block for {Bytes.Label(Test, Text)}`)

                    if not Match then
                        continue
                    end

                    if Literals < 5 then
                        Test:Fail(
                            "the number of literal bytes at the end of the block",
                            "5 or more",
                            tostring(Literals)
                        )
                    end

                    if #Text - Match < 12 then
                        Test:Fail(
                            "the distance from the last match to the end of the data",
                            "12 bytes or more",
                            `{#Text - Match} bytes`
                        )
                    end
                end
            end,
        },
        {
            Name = "compresses 256 KiB (LZ4 block format)",
            Level = "Strict",
            Expect = "262144 bytes of repeated text come back complete from the block",
            Fix = "Use size_t for positions and lengths, and limit the offset to 65535. Positions in 16 bits overflow after 64 KiB",
            Run = function(Test: Test)
                CheckBlock(Test, string.rep("0123456789abcdef", 16384))
            end,
        },
        {
            Name = "refuses data that is not text",
            Level = "Strict",
            Expect = "nil and a table raise an error",
            Fix = "Read argument 1 with luaL_checklstring. lua_tolstring gives a null pointer for these types, and the client can crash",
            Run = function(Test: Test)
                Test:Rejects("lz4compress(nil)", Test.Target, nil)
                Test:Rejects("lz4compress of a table", Test.Target, {})
            end,
        },
    },
}

return Definition
