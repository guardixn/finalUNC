local Bytes = require("@finalUNC/Support/Files/Bytes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"lz4compress">

type Block = {
    Text: string,
    LastLiterals: number,
    LastMatch: number?,
}

local LongField: number, ShortestMatch: number = 15, 4
local Sample: string = "Hello, world! Hello, world! Goodbye, world!"

local function ReadLength(Data: string, Position: number, Length: number): (number?, number)
    if Length < LongField then
        return Length, Position
    end

    while true do
        local Extra: number? = string.byte(Data, Position)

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

local function Repeat(Output: { number }, Offset: number, Length: number): ()
    for _ = 1, Length do
        table.insert(Output, Output[#Output - Offset + 1])
    end
end

local function Decompress(Data: string): Block?
    local Output: { number }, Position: number, LastMatch: number? = {}, 1, nil

    while Position <= #Data do
        local Token: number = string.byte(Data, Position)
        local Literals: number?, First: number = ReadLength(Data, Position + 1, bit32.rshift(Token, 4))

        if not Literals or First + Literals - 1 > #Data then
            return nil
        end

        for Current: number = First, First + Literals - 1 do
            table.insert(Output, (string.byte(Data, Current)))
        end

        Position = First + Literals

        if Position > #Data then
            return {
                Text = JoinBytes(Output),
                LastLiterals = Literals,
                LastMatch = LastMatch,
            }
        end

        local Low: number?, High: number? = string.byte(Data, Position, Position + 1)
        local Copied: number?, Next: number = ReadLength(Data, Position + 2, bit32.band(Token, 15))
        local Offset: number = (Low or 0) + (High or 0) * 256

        if not High or not Copied or Offset == 0 or Offset > #Output then
            return nil
        end

        LastMatch, Position = #Output, Next
        Repeat(Output, Offset, Copied + ShortestMatch)
    end

    return nil
end

local function Compress(Test: Test, Text: string): string
    local What: string = `lz4compress of {Bytes.Label(Test, Text)}`

    return Test:Type(Test:Runs(What, Test.Target, Text), "string", `the result of {What}`)
end

local function CheckBlock(Test: Test, Text: string): Block
    local Label: string = Bytes.Label(Test, Text)
    local Block: Block = Decompress(Compress(Test, Text))
        or Test:Fail(
            `the block for {Label}`,
            "a block that follows the LZ4 block format",
            "a block with a wrong length or offset"
        )

    Bytes.Equal(Test, Block.Text, Text, `the data in the block for {Label}`)

    return Block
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
                    local Block: Block = CheckBlock(Test, Text)

                    if not Block.LastMatch then
                        continue
                    end

                    if Block.LastLiterals < 5 then
                        Test:Fail(
                            "the number of literal bytes at the end of the block",
                            "5 or more",
                            tostring(Block.LastLiterals)
                        )
                    end

                    local Distance: number = #Text - Block.LastMatch

                    if Distance < 12 then
                        Test:Fail(
                            "the distance from the last match to the end of the data",
                            "12 bytes or more",
                            `{Distance} bytes`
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
        {
            Name = "gives the right result for new random data",
            Level = "Core",
            Expect = "another decoder gets data that nobody has seen before from the result",
            Fix = "Write a raw LZ4 block of the bytes of this call, without a frame and without the size in front",
            Run = function(Test: Test)
                Judge.CheckPuzzle(Test, "lz4compress", function(Input: string): unknown
                    return Bytes.ToHex(Test:Type(Test.Target(Input), "string", "the result"))
                end)
            end,
        },
    },
}

return Definition
