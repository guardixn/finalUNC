local Packer = require("@finalUNC/Report/Packer")
local ShareHints = require("@finalUNC/Report/ShareHints")
local Types = require("@finalUNC/Types")

type Memory = {
    WasAbsent: { [boolean]: boolean },
}

local ShareLink = {
    Site = "https://sevenv1.github.io/finalUNC/",
}

-- site/unpack.js reads this format. Change both together. Old links keep working, because each build has its own names file
local HashLimit: number = 4294967291
local LongestText: number = 40
local FirstYear: number = 2026
local Order: { string } = { "Working", "Missing", "Skipped", "Absent", "Partial", "Broken" }

local function Shorten(Text: string): string
    local Clean: string = string.gsub(Text, "%c", " ")

    return string.sub(Clean, 1, LongestText)
end

-- C, P and T: the check needs a setting. The other letters are from ShareHints: A always runs, L needs the lobby, N hardly ever runs
local function ClassOf(Definition: Types.Definition, Case: Types.Case, Hints: string, Position: number): string
    local Switch: Types.Switch? = Case.OptIn or Definition.OptIn
    local Hint: string = string.sub(Hints, Position, Position)

    return Switch and string.sub(Switch, 1, 1) or Hint ~= "" and Hint or "S"
end

-- Everything that the page must know to read a link changes this number, so each number has its own names file
local function NumberOf(Version: string, Definitions: { Types.Definition }): number
    local Number: number = 0

    local function Add(Text: string): ()
        for Position: number = 1, #Text do
            Number = (Number * 31 + string.byte(Text, Position)) % HashLimit
        end

        Number = (Number * 31 + 10) % HashLimit
    end

    Add(Version)

    for _, v: Types.Definition in Definitions do
        local Popularity: string, Hints: string = ShareHints.Of(v.Name)

        Add(`{v.Name} {v.Tier} {Popularity}`)

        for Position: number, Case: Types.Case in v.Cases do
            Add(`{Case.Name} {ClassOf(v, Case, Hints, Position)}{string.sub(Case.Level or "Core", 1, 1)}`)
        end
    end

    return Number % 2 ^ 18
end

local function AddFacts(Self: Packer.Packer, Info: Types.Info, Summary: Types.Summary): ()
    local Release: string? = string.match(Info.Roblox, "^0%.(%d+)%.")
    local Year: string?, Month: string?, Day: string? = string.match(Info.Date, "^(%d+)%-(%d+)%-(%d+)")
    local Age: number = (tonumber(Year) or 0) - FirstYear

    Packer.Text(Self, Shorten(Info.Executor))
    Packer.Text(Self, Shorten(Info.ExecutorVersion))
    Packer.Number(Self, (tonumber(Release) or 0) % 4096, 4096)
    Packer.Number(Self, math.clamp(Age, 0, 63), 64)
    Packer.Number(Self, (tonumber(Month) or 1) - 1, 12)
    Packer.Number(Self, (tonumber(Day) or 1) - 1, 31)
    Packer.Number(Self, math.clamp(math.ceil(Summary.Seconds), 0, 1023), 1024)
    Packer.Number(Self, Summary.IsLenient and 1 or 0, 2)
end

local function CodeOf(Record: Types.Record?): string
    if not Record then
        return "Absent"
    end

    for _, v: Types.CaseResult in Record.Cases do
        if v.State ~= "NotRun" then
            return table.find(Order, Record.Status) and Record.Status or "Broken"
        end
    end

    return Record.Status == "Broken" and "Broken" or "Missing"
end

local function AddChecks(
    Self: Packer.Packer,
    Definition: Types.Definition,
    Record: Types.Record,
    Status: string,
    Hints: string,
    IsLenient: boolean
): ()
    local WasSkipped: boolean = false

    for Position: number, v: Types.CaseResult in Record.Cases do
        if IsLenient and v.Level == "Strict" then
            continue
        end

        local Class: string = ClassOf(Definition, Definition.Cases[Position], Hints, Position)
        local Follows: boolean = Class == "A" or Class == "S"
        local HasRun: boolean = v.State == "Passed" or v.State == "Failed"

        Packer.Bit(
            Self,
            `Skip{Status == "Skipped" and 1 or 0}{Class}{Follows and WasSkipped and 1 or 0}`,
            not HasRun,
            2
        )

        if Follows then
            WasSkipped = not HasRun
        end

        if HasRun and Status ~= "Working" then
            Packer.Bit(Self, `Fail{Status}{v.Level}`, v.State == "Failed", 3)
        elseif not HasRun and Status ~= "Working" and Status ~= "Partial" then
            Packer.Bit(Self, "NotRun", v.State ~= "Skipped", 1)
        end
    end
end

local function AddFunction(
    Self: Packer.Packer,
    Memory: Memory,
    Definition: Types.Definition,
    Record: Types.Record?,
    IsLenient: boolean
): ()
    local IsExtra: boolean, Code: string = Definition.Tier == "Extra", CodeOf(Record)
    local Popularity: string, Hints: string = ShareHints.Of(Definition.Name)

    Packer.Choice(Self, `Status{Popularity}{IsExtra and 1 or 0}{Memory.WasAbsent[IsExtra] and 1 or 0}`, Code, Order, 4)
    Memory.WasAbsent[IsExtra] = Code == "Absent"

    if Record and Code ~= "Missing" then
        AddChecks(Self, Definition, Record, Code, Hints, IsLenient)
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

    local ByName: { [string]: Types.Record }, Self: Packer.Packer = {}, Packer.New()
    local Memory: Memory = {
        WasAbsent = {},
    }

    for _, v: Types.Record in Records do
        ByName[v.Name] = v.Category ~= "Custom" and v or nil
    end

    AddFacts(Self, Info, Summary)

    for _, v: Types.Definition in Definitions do
        AddFunction(Self, Memory, v, ByName[v.Name], Summary.IsLenient)
    end

    return `{ShareLink.Site}#{Packer.Letters(NumberOf(Info.Version, Definitions), 3)}{Packer.Close(Self)}`
end

return ShareLink
