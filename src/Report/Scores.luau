local Types = require("@finalUNC/Types")

local Scores = {}

local function Percent(Earned: number, Possible: number): number
    if Possible == 0 then
        return 0
    end

    return math.floor(Earned / Possible * 1000 + 1e-6) / 10
end

local function FindNeeds(Record: Types.Record): (boolean, boolean)
    local NeedsLobby: boolean, NeedsUser: boolean = false, false

    for _, v: Types.CaseResult in Record.Cases do
        NeedsLobby = NeedsLobby or v.NeedsLobby == true
        NeedsUser = NeedsUser or v.NeedsUser == true
    end

    return NeedsLobby, NeedsUser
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
    local OptionalWorking: number = 0
    local Protections: number, Unproven: number, Unanswered: number = 0, 0, 0

    for _, v: Types.Record in Records do
        local NeedsLobby: boolean, NeedsUser: boolean = FindNeeds(v)

        Protections += v.Tier == "Security" and 1 or 0
        Unproven += NeedsLobby and 1 or 0
        Unanswered += NeedsUser and 1 or 0

        if Counts[v.Status] then
            Counts[v.Status] += 1
        end

        ChecksPassed += v.Passed
        ChecksRun += v.Passed + v.Failed

        if IsCounted(v) then
            Earned[v.Tier] = (Earned[v.Tier] or 0) + v.Credit
            Possible[v.Tier] = (Possible[v.Tier] or 0) + 1
            OptionalWorking += v.Tier == "Optional" and v.Status == "Working" and 1 or 0
        end
    end

    local Total: number = (Earned.Standard or 0) + (Earned.Extended or 0)
    local TotalPossible: number = (Possible.Standard or 0) + (Possible.Extended or 0)

    return {
        Score = Percent(Total, TotalPossible),
        StandardScore = Percent(Earned.Standard or 0, Possible.Standard or 0),
        ExtendedScore = Percent(Earned.Extended or 0, Possible.Extended or 0),
        SecurityScore = Percent(Earned.Security or 0, Possible.Security or 0),
        HasScore = not Problem and TotalPossible > 0,
        HasStandard = (Possible.Standard or 0) > 0,
        HasExtended = (Possible.Extended or 0) > 0,
        HasSecurity = (Possible.Security or 0) > 0,
        Protections = Protections,
        ProtectionsTested = Possible.Security or 0,
        OptionalFound = Possible.Optional or 0,
        OptionalWorking = OptionalWorking,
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
