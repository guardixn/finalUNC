local Values = {}

local TextLimit: number = 160
local Letters: string = "abcdefghijklmnopqrstuvwxyz"
local Symbols: string = `{Letters}0123456789`
local Source: Random? = nil

local function Clean(Text: string): string
    local Short: string = Text

    if #Text > TextLimit then
        Short = `{string.sub(Text, 1, TextLimit)}... ({#Text} bytes)`
    end

    return (
        string.gsub(Short, "[%c\128-\255]", function(Byte: string)
            return string.format("\\x%02X", string.byte(Byte))
        end)
    )
end

local function DescribeTable(Value: { [unknown]: unknown }): string
    local Count: number = 0

    for _ in next, Value do
        Count += 1
    end

    return `a table with {Count} {Count == 1 and "entry" or "entries"}`
end

local function DescribeFunction(Value: (...any) -> ...any): string
    local Name: string? = debug.info(Value, "n")

    return Name and Name ~= "" and `function {Name}` or "an unnamed function"
end

function Values.Describe(Value: any): string
    if typeof(Value) == "nil" or typeof(Value) == "boolean" or typeof(Value) == "number" then
        return tostring(Value)
    elseif typeof(Value) == "string" then
        return `"{Clean(Value)}"`
    elseif typeof(Value) == "table" then
        return DescribeTable(Value)
    elseif typeof(Value) == "function" then
        return DescribeFunction(Value)
    elseif typeof(Value) == "buffer" then
        return `a buffer of {buffer.len(Value)} bytes`
    end

    local Kind: string = typeof(Value)
    local Success: boolean, Text: unknown = pcall(tostring, Value)

    if not Success or type(Text) ~= "string" then
        return `a value of type {Kind}`
    end

    return string.sub(Text, 1, #Kind + 1) == `{Kind}:` and Text or `{Kind} {Clean(Text)}`
end

local function AreNaN(A: unknown, B: unknown): boolean
    return type(A) == "number" and type(B) == "number" and A ~= A and B ~= B
end

function Values.AreEqual(A: unknown, B: unknown): boolean
    return A == B or AreNaN(A, B)
end

local function IsSameObject(A: unknown, B: unknown): boolean
    return type(A) == "userdata" and type(B) == "userdata" and typeof(A) == typeof(B) and A == B
end

function Values.Find(List: { [unknown]: unknown }, Value: unknown): unknown
    local Wanted: { [unknown]: boolean } = {}

    if Value ~= nil and not AreNaN(Value, Value) then
        Wanted[Value] = true
    end

    for Key: unknown, v: unknown in next, List do
        if Wanted[v] or IsSameObject(v, Value) or AreNaN(v, Value) then
            return Key
        end
    end

    return nil
end

function Values.Has(List: { [unknown]: unknown }, Value: unknown): boolean
    return Values.Find(List, Value) ~= nil
end

local function CountFrom(Value: any): ()
    for _ = Value, 1 do
        break
    end
end

function Values.TypeOf(Value: unknown): string
    local Kind: string = typeof(Value)

    if Kind == "number" or Kind == "string" then
        return Kind
    end

    local _, Problem: unknown = pcall(CountFrom, Value)

    return type(Problem) == "string" and string.match(Problem, "number expected, got (.+)%)$") or Kind
end

local function Compare(Got: any, Want: any, Path: string, Seen: { [unknown]: unknown }): (string?, unknown, unknown)
    if type(Got) ~= "table" or type(Want) ~= "table" then
        if Values.AreEqual(Got, Want) then
            return nil, nil, nil
        end

        return Path, Got, Want
    end

    if Seen[Want] == Got then
        return nil, nil, nil
    end

    Seen[Want] = Got

    for Key: unknown, Value: unknown in next, Want do
        local Where: string?, A: unknown, B: unknown =
            Compare(rawget(Got, Key), Value, `{Path}[{Values.Describe(Key)}]`, Seen)

        if Where then
            return Where, A, B
        end
    end

    for Key: unknown, Value: unknown in next, Got do
        if rawget(Want, Key) == nil then
            return `{Path}[{Values.Describe(Key)}]`, Value, nil
        end
    end

    return nil, nil, nil
end

function Values.Difference(Got: unknown, Want: unknown): (string?, unknown, unknown)
    return Compare(Got, Want, "value", {})
end

function Values.Reseed(Seed: number): ()
    Source = Random.new(Seed)
end

function Values.RandomNumber(First: number?, Last: number?): number
    local Current: Random = Source or Random.new()

    Source = Current

    return Current:NextInteger(First or 100000, Last or 999999)
end

function Values.RandomText(Length: number, Characters: string?): string
    local From: string, Text: { string } = Characters or Symbols, {}

    for Index: number = 1, Length do
        local Position: number = Values.RandomNumber(1, #From)

        Text[Index] = string.sub(From, Position, Position)
    end

    return table.concat(Text)
end

function Values.RandomName(Length: number?): string
    return `{string.upper(Values.RandomText(1, Letters))}{Values.RandomText((Length or 10) - 1, Letters)}`
end

function Values.Shuffle<T>(List: { T }): { T }
    local Result: { T } = {}

    for Position: number, v: T in List do
        local Other: number = Values.RandomNumber(1, Position)

        Result[Position] = Result[Other]
        Result[Other] = v
    end

    return Result
end

return Values
