local Types = require("@finalUNC/Types")

local Scores = {}

local function Percent(Earned: number, Possible: number): number
    if Possible == 0 then
        return 0
    end

    return math.floor(Earned / Possible * 1000 + 1e-6) / 10
end

local function Look(Record: Types.Record): (boolean, boolean, boolean)
    local NeedsLobby: boolean, NeedsUser: boolean, IsLenient: boolean = false, false, false

    for _, v: Types.CaseResult in Record.Cases do
        NeedsLobby = NeedsLobby or v.NeedsLobby == true
        NeedsUser = NeedsUser or v.NeedsUser == true
        IsLenient = IsLenient or v.IsLeftOut == true
    end

    return NeedsLobby, NeedsUser, IsLenient
end

local function IsCounted(Record: Types.Record): boolean
    return Record.Credit > 0 or Record.Status == "Broken" or Record.Status == "Missing"
end

function Scores.Summarize(Records: { Types.Record }, Elapsed: number, Problem: string?): Types.Summary
    local Earned: { [Types.Tier]: number }, Possible: { [Types.Tier]: number } = {}, {}
    local Counts: Types.Counts = {
        Working = 0,
        Partial = 0,
        Broken = 0,
        Missing = 0,
        Skipped = 0,
    }

    local ChecksPassed: number, ChecksRun: number = 0, 0
    local StandardWorks: number, ExtrasFound: number, ExtrasWorking: number = 0, 0, 0
    local Protections: number, Unproven: number, Unanswered: number = 0, 0, 0
    local IsLenient: boolean = false

    for _, v: Types.Record in Records do
        local NeedsLobby: boolean, NeedsUser: boolean, HasLeftOut: boolean = Look(v)

        Protections += v.Tier == "Security" and 1 or 0
        Unproven += NeedsLobby and 1 or 0
        Unanswered += NeedsUser and 1 or 0
        IsLenient = IsLenient or HasLeftOut

        if Counts[v.Status] then
            Counts[v.Status] += 1
        end

        ChecksPassed += v.Passed
        ChecksRun += v.Passed + v.Failed

        if IsCounted(v) then
            Earned[v.Tier] = (Earned[v.Tier] or 0) + v.Credit
            Possible[v.Tier] = (Possible[v.Tier] or 0) + 1
            StandardWorks += v.Tier == "Standard" and v.Credit > 0 and 1 or 0

            if v.Tier == "Extra" and v.Status ~= "Missing" then
                ExtrasFound += 1
                ExtrasWorking += v.Status == "Working" and 1 or 0
            end
        end
    end

    return {
        Score = Percent(Earned.Standard or 0, Possible.Standard or 0),
        LenientScore = Percent(StandardWorks, Possible.Standard or 0),
        SecurityScore = Percent(Earned.Security or 0, Possible.Security or 0),
        IsLenient = IsLenient,
        HasScore = not Problem and (Possible.Standard or 0) > 0,
        HasSecurity = (Possible.Security or 0) > 0,
        Protections = Protections,
        ProtectionsTested = Possible.Security or 0,
        ExtrasFound = ExtrasFound,
        ExtrasWorking = ExtrasWorking,
        Unproven = Unproven,
        Unanswered = Unanswered,
        Problem = Problem,
        Counts = Counts,
        ChecksPassed = ChecksPassed,
        ChecksRun = ChecksRun,
        Functions = #Records,
        Seconds = Elapsed,
    }
end

return Scores
