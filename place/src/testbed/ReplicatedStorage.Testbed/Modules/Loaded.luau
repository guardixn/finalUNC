local Number: number = 4217
local Word: string = "snow"
local Marker: {[string]: any} = {
    TestbedMarker = 4217,
    TestbedWord = "snow"
}

local Loaded: {[string]: any} = {
    Marker = Marker
}

TestbedModule = "loaded"

function Loaded.Read(): (number, string, any)
    return Number, Word, Marker
end

function Loaded.Write(First: number, Second: string): ()
    Number, Word = First, Second
end

function Loaded.Constants(): (string, number, number)
    return "frost", 1234.5, 987654321
end

function Loaded.Outer(Value: number): (() -> number, () -> string)
    local function First(): number
        Value += 1

        return Value
    end

    local function Second(): string
        return "second proto"
    end

    return First, Second
end

function Loaded.Count(First: number, Second: number, ...: any): (number, number)
    return First + Second, select("#", ...)
end

function Loaded.Call(Function: (...any) -> ...any, ...: any): ...any
    return Function(...)
end

return Loaded