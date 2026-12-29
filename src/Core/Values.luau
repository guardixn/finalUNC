local Values: {[string]: any} = {}

local TextLimit: number = 160
local Letters: string = "abcdefghijklmnopqrstuvwxyz"
local Symbols: string = `{Letters}0123456789`
local Source: Random? = nil

local function Clean(Text: string): string
    local Short: string = Text

    if #Text > TextLimit then
        Short = `{string.sub(Text, 1, TextLimit)}... ({#Text} bytes)`
    end

    return (string.gsub(Short, "[%c\128-\255]", function(Byte: string)
        return string.format("\\x%02X", string.byte(Byte))
    end))
end

local function DescribeTable(Value: {[any]: any}): string
    local Count: number = 0

    for _ in next, Value do
        Count += 1
    end

    return `a table with {Count} {Count == 1 and "entry" or "entries"}`
end

local function DescribeFunction(Value: any): string
    local Name: string? = debug.info(Value, "n")

    return Name and Name ~= "" and `function {Name}` or "an unnamed function"
end

function Values.Describe(Value: any): string
    local Kind: string = typeof(Value)

    if Kind == "nil" or Kind == "boolean" or Kind == "number" then
        return tostring(Value)
    elseif Kind == "string" then
        return `"{Clean(Value)}"`
    elseif Kind == "table" then
        return DescribeTable(Value)
    elseif Kind == "function" then
        return DescribeFunction(Value)
    elseif Kind == "buffer" then
        return `a buffer of {buffer.len(Value)} bytes`
    end

    local Success: boolean, Text: any = pcall(tostring, Value)

    if not Success or type(Text) ~= "string" then
        return `a value of type {Kind}`
    end

    return string.sub(Text, 1, #Kind + 1) == `{Kind}:` and Text or `{Kind} {Clean(Text)}`
end

local function AreNaN(A: any, B: any): boolean
    return type(A) == "number" and type(B) == "number" and A ~= A and B ~= B
end

function Values.AreEqual(A: any, B: any): boolean
    return A == B or AreNaN(A, B)
end

local function IsSameObject(A: any, B: any): boolean
    return type(A) == "userdata" and type(B) == "userdata" and typeof(A) == typeof(B) and A == B
end

function Values.Find(List: {[any]: any}, Value: any): any
    local Wanted: {[any]: boolean} = {}

    if Value ~= nil and not AreNaN(Value, Value) then
        Wanted[Value] = true
    end

    for Key: any, v: any in next, List do
        if Wanted[v] or IsSameObject(v, Value) or AreNaN(v, Value) then
            return Key
        end
    end

    return nil
end

function Values.Has(List: {[any]: any}, Value: any): boolean
    return Values.Find(List, Value) ~= nil
end

local function CountFrom(Value: any): ()
    for _ = Value, 1 do
        break
    end
end

function Values.TypeOf(Value: any): string
    local Kind: string = typeof(Value)

    if Kind == "number" or Kind == "string" then
        return Kind
    end

    local _, Problem: any = pcall(CountFrom, Value)

    return type(Problem) == "string" and string.match(Problem, "number expected, got (.+)%)$") or Kind
end

local function Compare(Got: any, Want: any, Path: string, Seen: {[any]: any}): (string?, any, any)
    if type(Got) ~= "table" or type(Want) ~= "table" then
        if Values.AreEqual(Got, Want) then
            return nil
        end

        return Path, Got, Want
    end

    if Seen[Want] == Got then
        return nil
    end

    Seen[Want] = Got

    for Key: any, Value: any in next, Want do
        local Where: string?, A: any, B: any = Compare(rawget(Got, Key), Value, `{Path}[{Values.Describe(Key)}]`, Seen)

        if Where then
            return Where, A, B
        end
    end

    for Key: any, Value: any in next, Got do
        if rawget(Want, Key) == nil then
            return `{Path}[{Values.Describe(Key)}]`, Value, nil
        end
    end

    return nil
end

function Values.Difference(Got: any, Want: any): (string?, any, any)
    return Compare(Got, Want, "value", {})
end

function Values.Reseed(Seed: number): ()
    Source = Random.new(Seed)
end

function Values.RandomNumber(First: number?, Last: number?): number
    if not Source then
        Source = Random.new()
    end

    return Source:NextInteger(First or 100000, Last or 999999)
end

function Values.RandomText(Length: number, Characters: string?): string
    local From: string, Text: {string} = Characters or Symbols, {}

    for Index: number = 1, Length do
        local Position: number = Values.RandomNumber(1, #From)

        Text[Index] = string.sub(From, Position, Position)
    end

    return table.concat(Text)
end

function Values.RandomName(Length: number?): string
    return `{string.upper(Values.RandomText(1, Letters))}{Values.RandomText((Length or 10) - 1, Letters)}`
end

function Values.Shuffle(List: {any}): {any}
    local Result: {any} = {}

    for Position: number, v: any in List do
        local Other: number = Values.RandomNumber(1, Position)

        Result[Position] = Result[Other]
        Result[Other] = v
    end

    return Result
end

return Values