export type Counter = { [number]: number }

export type Packer = {
    Bytes: { number },
    Low: number,
    Range: number,
    Cache: number,
    Waiting: number,
    Sum: number,
    Counters: { [string]: Counter },
}

-- A range coder: likely values cost much less than one bit. site/unpack.js does the same steps in the other direction
local Packer = {}

local Alphabet: string = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local Full: number, Top: number, Least: number = 2 ^ 32, 2 ^ 24, 2 ^ 24
local Step: number, Finest: number = 10, 32

function Packer.New(): Packer
    return {
        Bytes = {},
        Low = 0,
        Range = Full - 1,
        Cache = 0,
        Waiting = 0,
        Sum = 0,
        Counters = {},
    }
end

local function Push(Self: Packer): ()
    if Self.Low < Full - Top or Self.Low >= Full then
        local Carry: number = Self.Low >= Full and 1 or 0

        Self.Bytes[#Self.Bytes + 1] = (Self.Cache + Carry) % 256

        for _ = 1, Self.Waiting do
            Self.Bytes[#Self.Bytes + 1] = (255 + Carry) % 256
        end

        Self.Cache, Self.Waiting = math.floor(Self.Low / Top) % 256, 0
    else
        Self.Waiting += 1
    end

    Self.Low = Self.Low % Top * 256
end

local function Settle(Self: Packer): ()
    while Self.Range < Least do
        Self.Range *= 256
        Push(Self)
    end
end

function Packer.Number(Self: Packer, Value: number, Count: number): ()
    Self.Range = math.floor(Self.Range / Count)
    Self.Low += Value * Self.Range
    Self.Sum = (Self.Sum * 31 + Value + 1) % 4093
    Settle(Self)
end

function Packer.Bit(Self: Packer, Name: string, Value: boolean, Start: number): ()
    local Counter: Counter = Self.Counters[Name] or { Start, Start }
    local Share: number = math.floor(65536 * Counter[1] / (Counter[1] + Counter[2]))
    local Bound: number = math.floor(Self.Range / 65536) * math.clamp(Share, Finest, 65536 - Finest)

    Self.Counters[Name] = Counter

    if Value then
        Self.Low += Bound
        Self.Range -= Bound
        Counter[2] += Step
    else
        Self.Range = Bound
        Counter[1] += Step
    end

    Self.Sum = (Self.Sum * 31 + (Value and 2 or 1)) % 4093
    Settle(Self)
end

function Packer.Choice(Self: Packer, Name: string, Value: string, Order: { string }, Start: number): ()
    for Position: number = 1, #Order - 1 do
        Packer.Bit(Self, `{Name}{Position}`, Value == Order[Position], Start)

        if Value == Order[Position] then
            return
        end
    end
end

local Kinds: { string } = { "Lower", "Digit", "Dot", "End", "Upper", "Other" }

local function KindOf(Byte: number): (string, number, number)
    if Byte >= 97 and Byte <= 122 then
        return "Lower", Byte - 97, 26
    elseif Byte >= 48 and Byte <= 57 then
        return "Digit", Byte - 48, 10
    elseif Byte == 46 then
        return "Dot", 0, 1
    elseif Byte >= 65 and Byte <= 90 then
        return "Upper", Byte - 65, 26
    end

    return "Other", Byte, 256
end

function Packer.Text(Self: Packer, Text: string): ()
    local Last: string = "Start"

    for Position: number = 1, #Text do
        local Kind: string, Value: number, Count: number = KindOf(string.byte(Text, Position))

        Packer.Choice(Self, `Text{Last}`, Kind, Kinds, 4)
        Packer.Number(Self, Value, Count)
        Last = Kind
    end

    Packer.Choice(Self, `Text{Last}`, "End", Kinds, 4)
end

-- The shortest number that is still inside the last range. The reader adds zeros after the end
local function Finish(Self: Packer): ()
    local Last: number = Self.Low + Self.Range - 1

    for Bits: number = 32, 0, -1 do
        local Short: number = math.ceil(Self.Low / 2 ^ Bits) * 2 ^ Bits

        if Short <= Last then
            Self.Low = Short
            break
        end
    end

    for _ = 1, 5 do
        Push(Self)
    end
end

function Packer.Letters(Value: number, Length: number): string
    local Text: string = ""

    for _ = 1, Length do
        Text = `{string.sub(Alphabet, Value % 64 + 1, Value % 64 + 1)}{Text}`
        Value = math.floor(Value / 64)
    end

    return Text
end

function Packer.Close(Self: Packer): string
    local Letters: { string }, Value: number, Bits: number = {}, 0, 0

    Packer.Number(Self, Self.Sum, 4093)
    Finish(Self)

    for Position: number = 2, #Self.Bytes do
        Value, Bits = Value * 256 + Self.Bytes[Position], Bits + 8

        while Bits >= 6 do
            Letters[#Letters + 1] = Packer.Letters(math.floor(Value / 2 ^ (Bits - 6)), 1)
            Bits -= 6
            Value %= 2 ^ Bits
        end
    end

    if Bits > 0 then
        Letters[#Letters + 1] = Packer.Letters(Value * 2 ^ (6 - Bits), 1)
    end

    return (string.gsub(table.concat(Letters), "A+$", ""))
end

return Packer
