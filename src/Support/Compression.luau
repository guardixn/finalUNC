local Compression = {}

local LongLength: number, ShortestMatch: number, LargestRatio: number = 15, 4, 255

local function ReadLength(Source: buffer, Position: number, Short: number): (number, number)
    local Length: number, Next: number = Short, Position

    if Short == LongLength then
        repeat
            local Byte: number = buffer.readu8(Source, Next)

            Length += Byte
            Next += 1
        until Byte ~= 255
    end

    return Length, Next
end

local function DecodeLz4(Source: buffer, Size: number): string
    local Result: buffer, End: number = buffer.create(Size), buffer.len(Source)
    local From: number, To: number, Length: number = 0, 0, 0

    while From < End do
        local Token: number = buffer.readu8(Source, From)

        Length, From = ReadLength(Source, From + 1, Token // 16)
        buffer.copy(Result, To, Source, From, Length)
        From += Length
        To += Length

        if From == End then
            break
        end

        local Distance: number = buffer.readu16(Source, From)

        Length, From = ReadLength(Source, From + 2, Token % 16)
        Length += ShortestMatch

        for Position = To, To + Length - 1 do
            buffer.writeu8(Result, Position, buffer.readu8(Result, Position - Distance))
        end

        To += Length
    end

    return buffer.tostring(Result)
end

function Compression.FromLz4(Data: string, Size: number): string?
    if Size > #Data * LargestRatio then
        return nil
    end

    local Success: boolean, Text: string = pcall(DecodeLz4, buffer.fromstring(Data), Size)

    return Success and Text or nil
end

function Compression.FromZstandard(Data: string): string?
    local Success: boolean, Text: string = pcall(function(): string
        return buffer.tostring(
            game:GetService("EncodingService"):DecompressBuffer(buffer.fromstring(Data), Enum.CompressionAlgorithm.Zstd)
        )
    end)

    return Success and Text or nil
end

return Compression
