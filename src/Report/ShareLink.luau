local Types = require("@finalUNC/Types")

type Writer = {
    Letters: { string },
    Value: number,
    Bits: number,
}

local ShareLink = {
    Site = "https://sevenv1.github.io/finalUNC/",
}

-- The page in site/ reads this format. Give it a new number when you change something here
local Format: string = "1"
local Alphabet: string = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local HashLimit: number = 4294967291
local LongestText: number = 40

local States: { [Types.State]: number } = {
    NotRun = 0,
    Passed = 1,
    Failed = 2,
    Skipped = 3,
}

local OneState: { [Types.State]: number } = {
    Passed = 1,
    Skipped = 2,
    NotRun = 3,
}

local ManyStates: { [Types.Status]: number } = {
    Working = 4,
    Partial = 5,
    Broken = 6,
    Skipped = 7,
}

local function Write(Writer: Writer, Value: number, Bits: number): ()
    for Bit: number = Bits - 1, 0, -1 do
        Writer.Value = Writer.Value * 2 + bit32.extract(Value, Bit)
        Writer.Bits += 1

        if Writer.Bits == 6 then
            Writer.Letters[#Writer.Letters + 1] = string.sub(Alphabet, Writer.Value + 1, Writer.Value + 1)
            Writer.Value, Writer.Bits = 0, 0
        end
    end
end

local function Finish(Writer: Writer): string
    while Writer.Bits > 0 do
        Write(Writer, 0, 1)
    end

    return table.concat(Writer.Letters)
end

local function NewWriter(): Writer
    return {
        Letters = {},
        Value = 0,
        Bits = 0,
    }
end

local function Encode(Text: string): string
    local Writer: Writer = NewWriter()

    for Position: number = 1, #Text do
        Write(Writer, string.byte(Text, Position), 8)
    end

    return Finish(Writer)
end

local function Shorten(Text: string): string
    local Clean: string = string.gsub(Text, "%c", " ")

    return string.sub(Clean, 1, LongestText)
end

-- Two builds with the same functions and checks have the same number, so the page knows which names belong to the bits
local function NumberOf(Definitions: { Types.Definition }): string
    local Number: number = 0

    local function Add(Text: string): ()
        for Position: number = 1, #Text do
            Number = (Number * 31 + string.byte(Text, Position)) % HashLimit
        end

        Number = (Number * 31 + 10) % HashLimit
    end

    for _, v: Types.Definition in Definitions do
        Add(v.Name)

        for _, Case: Types.Case in v.Cases do
            Add(Case.Name)
        end
    end

    return string.format("%08x", Number)
end

local function CommonState(Record: Types.Record): Types.State?
    local First: Types.CaseResult? = Record.Cases[1]

    for _, v: Types.CaseResult in Record.Cases do
        if not First or v.State ~= First.State then
            return nil
        end
    end

    return First and First.State
end

local function AddRecord(Writer: Writer, Record: Types.Record?): ()
    if not Record then
        Write(Writer, 0, 3)
        return
    end

    local Common: Types.State? = Record.Status ~= "Broken" and CommonState(Record) or nil
    local Short: number? = Common and OneState[Common]

    if Short then
        Write(Writer, Short, 3)
        return
    end

    Write(Writer, ManyStates[Record.Status] or 0, 3)

    for _, v: Types.CaseResult in ManyStates[Record.Status] and Record.Cases or {} do
        Write(Writer, States[v.State] or 0, 2)
    end
end

function ShareLink.Write(
    Definitions: { Types.Definition },
    Records: { Types.Record },
    Info: Types.Info,
    Summary: Types.Summary
): string?
    if Summary.Problem or Summary.ChecksRun == 0 then
        return nil
    end

    local ByName: { [string]: Types.Record }, Writer: Writer = {}, NewWriter()

    for _, v: Types.Record in Records do
        ByName[v.Name] = v.Category ~= "Custom" and v or nil
    end

    for _, v: Types.Definition in Definitions do
        AddRecord(Writer, ByName[v.Name])
    end

    local Facts: string = table.concat({
        Shorten(Info.Executor),
        Shorten(Info.ExecutorVersion),
        Shorten(Info.Version),
        Shorten(Info.Roblox),
        Shorten(Info.Date),
        string.format("%.1f", Summary.Seconds),
        Summary.IsLenient and "lenient" or "strict",
    }, "\n")

    return `{ShareLink.Site}#{Format}.{NumberOf(Definitions)}.{Encode(Facts)}.{Finish(Writer)}`
end

return ShareLink
