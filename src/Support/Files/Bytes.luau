local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local Bytes = {}

local LongText: number = 160
local List: { string } = {}

for Value: number = 0, 255 do
    table.insert(List, string.char(Value))
end

Bytes.All = table.concat(List)
Bytes.AllBase64 =
    "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8gISIjJCUmJygpKissLS4vMDEyMzQ1Njc4OTo7PD0+P0BBQkNERUZHSElKS0xNTk9QUVJTVFVWV1hZWltcXV5fYGFiY2RlZmdoaWprbG1ub3BxcnN0dXZ3eHl6e3x9fn+AgYKDhIWGh4iJiouMjY6PkJGSk5SVlpeYmZqbnJ2en6ChoqOkpaanqKmqq6ytrq+wsbKztLW2t7i5uru8vb6/wMHCw8TFxsfIycrLzM3Oz9DR0tPU1dbX2Nna29zd3t/g4eLj5OXm5+jp6uvs7e7v8PHy8/T19vf4+fr7/P3+/w=="
Bytes.Base64Examples = {
    { "f", "Zg==" },
    { "fo", "Zm8=" },
    { "foo", "Zm9v" },
    { "foob", "Zm9vYg==" },
    { "fooba", "Zm9vYmE=" },
    { "foobar", "Zm9vYmFy" },
}

function Bytes.FromHex(Text: string): string
    return (
        string.gsub(string.gsub(Text, "%s", ""), "%x%x", function(Pair: string): string
            return string.char(tonumber(Pair, 16) or 0)
        end)
    )
end

function Bytes.ToHex(Text: string): string
    return (
        string.gsub(Text, ".", function(Byte: string): string
            return string.format("%02x", string.byte(Byte))
        end)
    )
end

function Bytes.FromBase64(Text: string): string
    local Alphabet: string = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    local Pieces: { string }, Value: number, Bits: number = {}, 0, 0

    for Character: string in string.gmatch(Text, "[%w+/]") do
        Value = Value * 64 + (string.find(Alphabet, Character, 1, true) or 1) - 1
        Bits += 6

        if Bits >= 8 then
            Bits -= 8
            table.insert(Pieces, string.char(Value // 2 ^ Bits))
            Value %= 2 ^ Bits
        end
    end

    return table.concat(Pieces)
end

function Bytes.Noise(Length: number): string
    local Pieces: { string } = {}

    for _ = 1, Length do
        table.insert(Pieces, string.char(Values.RandomNumber(0, 255)))
    end

    return table.concat(Pieces)
end

function Bytes.Label(Test: Types.Test, Text: string): string
    if #Text <= 40 then
        return Test.Describe(Text)
    end

    return `{Test.Describe(string.sub(Text, 1, 16))} and more, {#Text} bytes`
end

local function FirstDifference(Got: string, Want: string): number
    for Position: number = 1, #Want do
        if string.byte(Got, Position) ~= string.byte(Want, Position) then
            return Position
        end
    end

    return #Want + 1
end

function Bytes.Difference(Got: unknown, Want: string): string?
    if type(Got) ~= "string" then
        return `a value of type {typeof(Got)} and not the bytes`
    elseif Got == Want then
        return nil
    elseif #Got ~= #Want then
        return `{#Got} bytes and not {#Want}`
    end

    local Position: number = FirstDifference(Got, Want)

    return `byte {Position} is {string.byte(Got, Position)} and not {string.byte(Want, Position)}`
end

local function Extract(Test: Types.TestBase, Text: string, Position: number): string
    if Position > #Text then
        return `the end of the text after {#Text} bytes`
    end

    return `{Test.Describe(string.sub(Text, Position, Position + 31))} at byte {Position} of {#Text}`
end

function Bytes.Equal(Test: Types.TestBase, Got: unknown, Want: string, What: string, Causes: { [any]: string }?): ()
    if Causes and Got ~= nil and Got ~= Want and Causes[Got] then
        Test:Note(Causes[Got])
    end

    if type(Got) == "string" and Got ~= Want and math.max(#Got, #Want) > LongText then
        local Position: number = FirstDifference(Got, Want)

        Test:Fail(`the first wrong byte in {What}`, Extract(Test, Want, Position), Extract(Test, Got, Position))
    end

    Test:Equal(Got, Want, What)
end

function Bytes.CountKinds(Text: string): number
    local Seen: { [string]: boolean }, Count: number = {}, 0

    for Byte: string in string.gmatch(Text, ".") do
        if not Seen[Byte] then
            Seen[Byte] = true
            Count += 1
        end
    end

    return Count
end

function Bytes.CheckFresh(Test: Types.TestBase, What: string, Action: () -> unknown): ()
    local Seen: { [string]: boolean } = {}

    for _ = 1, 32 do
        local Result = Test:Type(Test:Runs(What, Action), "string", What)

        if Seen[Result] then
            Test:Fail(What, "a new value on each of 32 calls", `{Test.Describe(Result)} more than one time`)
        end

        Seen[Result] = true
    end
end

function Bytes.NeedEncodingService(Test: Types.TestBase): EncodingService
    local Success: boolean, Service: EncodingService = pcall(function(): EncodingService
        local _, _ = Enum.CompressionAlgorithm.Zstd, Enum.HashAlgorithm.Sha256

        return game:GetService("EncodingService")
    end)

    if not Success then
        Test:Skip("this Roblox client does not have EncodingService, so there is no second library to compare with")
    end

    return Service
end

return Bytes
