local Types = require("@finalUNC/Types")

export type Link = {
    Name: string,
    Address: string,
}

local Links: { Link } = {
    {
        Name = "Discord",
        Address = "discord.gg/nvvkcE4dfQ",
    },
    {
        Name = "GitHub",
        Address = "github.com/sevenv1/finalUNC",
    },
}

local Repository: string = "https://github.com/sevenv1/finalUNC/blob/main"

local Report = {
    Links = Links,
    LoadLine = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/sevenv1/finalUNC/main/finalUNC.luau"))()',
}

local Order: { Types.Status } = { "Broken", "Partial", "Missing", "Skipped", "Working" }

local Bad: { Types.Status } = { "Broken", "Partial", "Missing" }
local LineLimit: number = 110

local function Percent(Earned: number, Possible: number): number
    if Possible == 0 then
        return 0
    end

    return math.floor(Earned / Possible * 1000 + 1e-6) / 10
end

local function Seconds(Value: number): string
    return string.format("%.2fs", Value)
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

function Report.Summarize(Records: { Types.Record }, Elapsed: number, Problem: string?): Types.Summary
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

function Report.LinksOf(Record: Types.Record): { Link }
    if Record.Category == "Custom" then
        return {}
    end

    local File: string = string.gsub(string.gsub(Record.Name, "[^%w_%.%-]+", "-"), "%-+$", "")

    return {
        {
            Name = "Documentation",
            Address = `{Repository}/Documentation/{Record.Category}/{File}.md`,
        },
        {
            Name = "Code of the checks",
            Address = `{Repository}/src/Functions/{Record.Category}/{File}.luau`,
        },
    }
end

function Report.FindCauses(Records: { Types.Record }): ()
    for _, v: Types.Record in Records do
        local Uses: { [string]: boolean }, Causes: { string } = {}, {}

        for _, Case: Types.CaseResult in v.Cases do
            for Name: string in Case.State == "Failed" and Case.Uses or {} do
                Uses[Name] = true
            end
        end

        for _, Other: Types.Record in Records do
            if Uses[Other.Name] and Other.Name ~= v.Name and Other.Status == "Broken" then
                table.insert(Causes, Other.Name)
            end
        end

        v.Causes = #Causes > 0 and Causes or nil
    end
end

function Report.DescribeCauses(Record: Types.Record): string?
    local Causes: { string }? = Record.Causes

    if not Causes then
        return nil
    end

    return `{table.concat(Causes, ", ")}. The failed checks use {#Causes == 1 and "it, and it is" or "them, and they are"} broken too`
end

function Report.CaseText(Record: Types.Record, Case: Types.CaseResult, Info: Types.Info): string
    local IsFailed: boolean, Lines: { string } = Case.State == "Failed", {}

    local function Add(Caption: string, Value: string?): ()
        if Value and Value ~= "" then
            table.insert(Lines, `{Caption}: {Value}`)
        end
    end

    table.insert(Lines, `{Record.Name}: {Case.Name}`)
    table.insert(Lines, `{Case.Level == "Core" and "Core check" or "Edge case"}, {IsFailed and "failed" or "not run"}`)
    table.insert(Lines, "")

    if IsFailed then
        Add("Problem", Case.What)
        Add("Expected", Case.Expected)
        Add("Got", Case.Got)
        Add("Error", Case.Error)
        Add("How to fix", Case.Fix)
        Add("Fix first", Report.DescribeCauses(Record))
        Add("Stack", Case.Stack and `\n{Case.Stack}`)
    else
        Add("Reason", Case.Reason)
        Add("Expected", Case.Expect)
        Add("How to build it", Case.Fix)
    end

    for _, v: string in Case.Notes do
        Add("Note", v)
    end

    table.insert(Lines, "")
    Add("Signature", Record.Signature)

    for _, v: Link in Report.LinksOf(Record) do
        Add(v.Name, v.Address)
    end

    Add("Executor", `{Info.Executor} {Info.ExecutorVersion}`)
    Add("Roblox", Info.Roblox)

    if Record.Category ~= "Custom" then
        Add("Run only this", `shared.finalUNC = \{Only = \{"{Record.Name}"}, Seed = {Info.Seed}}`)
    end

    return table.concat(Lines, "\n")
end

function Report.CaseLines(Case: Types.CaseResult): { string }
    local Lines: { string } = {}

    if Case.State == "Failed" then
        table.insert(Lines, `[fail] {Case.Name}`)
        table.insert(Lines, `    problem:  {Case.What}`)
        table.insert(Lines, `    expected: {Case.Expected}`)
        table.insert(Lines, `    got:      {Case.Got}`)

        if Case.Error then
            table.insert(Lines, `    error:    {Case.Error}`)
        end

        table.insert(Lines, `    how to fix: {Case.Fix}`)
    elseif Case.State == "Skipped" then
        table.insert(Lines, `[skip] {Case.Name}: {Case.Reason}`)
    elseif Case.State == "NotRun" then
        table.insert(Lines, `[todo] {Case.Name}`)
        table.insert(Lines, `    expected: {Case.Expect}`)
        table.insert(Lines, `    how to implement: {Case.Fix}`)
    else
        table.insert(Lines, `[pass] {Case.Name}`)
    end

    for _, v: string in Case.Notes do
        table.insert(Lines, `    note: {v}`)
    end

    return Lines
end

function Report.RecordLines(Record: Types.Record): { string }
    local Lines: { string } = {
        `{Record.Name} - {Record.Status} ({Record.Passed} of {Record.Passed + Record.Failed} checks passed, {Seconds(
            Record.Seconds
        )})`,
        `  what it does: {Record.Purpose}`,
        `  signature: {Record.Signature}`,
    }

    for _, v: Link in Report.LinksOf(Record) do
        if v.Name == "Documentation" and Record.Status ~= "Working" then
            table.insert(Lines, `  page: {v.Address}`)
        end
    end

    if Record.Reason then
        table.insert(Lines, `  reason: {Record.Reason}`)
    end

    if Record.Causes then
        table.insert(Lines, `  fix first: {Report.DescribeCauses(Record)}`)
    end

    if Record.Blind then
        table.insert(Lines, `  not proven: {Record.Blind}`)
    end

    if Record.FoundAs and Record.FoundAs ~= Record.Name then
        table.insert(Lines, `  found under the other name {Record.FoundAs}`)
    end

    for _, v: Types.CaseResult in Record.Cases do
        for _, Line: string in Report.CaseLines(v) do
            table.insert(Lines, `  {Line}`)
        end
    end

    return Lines
end

function Report.Distrust(Problem: string): string
    return `there is no score. finalUNC tests itself first, and {Problem}. This executor or another script changes how pcall, xpcall, task.spawn or another basic function works. Join the game again and run only finalUNC`
end

local function DescribeScore(Summary: Types.Summary): string
    if Summary.Problem then
        return `Score: none, because the runner failed its own test: {Summary.Problem}`
    end

    return Summary.HasScore and `Score: {Summary.Score}%`
        or "Score: none, because no Standard or Extended function was tested"
end

local function CountNeeds(Count: number): string
    return Count == 1 and "1 function needs" or `{Count} functions need`
end

function Report.ProofLines(Summary: Types.Summary): { string }
    local Lines: { string } = {}

    if Summary.Unproven > 0 then
        table.insert(
            Lines,
            `{CountNeeds(Summary.Unproven)} the finalUNC lobby for the full proof. This does not change the score`
        )
    end

    if Summary.Unanswered > 0 then
        table.insert(
            Lines,
            `{CountNeeds(Summary.Unanswered)} your help for the full proof. Set Prompt = true in shared.finalUNC to get a question for each`
        )
    end

    return Lines
end

function Report.SummaryLines(Summary: Types.Summary, Info: Types.Info): { string }
    local Counts: Types.Counts = Summary.Counts
    local Lines: { string } = {
        `finalUNC {Info.Version}`,
        Info.ExecutorVersion ~= "" and `{Info.Executor} {Info.ExecutorVersion}` or Info.Executor,
        `Roblox {Info.Roblox}, {Info.Date}`,
        "",
        DescribeScore(Summary),
    }

    if Summary.HasStandard then
        table.insert(Lines, `  Standard: {Summary.StandardScore}%`)
    end

    if Summary.HasExtended then
        table.insert(Lines, `  Extended: {Summary.ExtendedScore}%`)
    end

    if Summary.OptionalFound > 0 then
        table.insert(Lines, `  Optional: {Summary.OptionalWorking} of {Summary.OptionalFound} work (not in the score)`)
    end

    if Summary.Protections > 0 then
        local Score: string = Summary.HasSecurity and `{Summary.SecurityScore}%` or "none"

        table.insert(
            Lines,
            `  Security: {Score} ({Summary.ProtectionsTested} of {Summary.Protections} protections tested)`
        )
    end

    table.insert(Lines, `Checks: {Summary.ChecksPassed} of {Summary.ChecksRun} passed`)
    table.insert(
        Lines,
        `Functions: {Counts.Working} working, {Counts.Partial} partial, {Counts.Broken} broken, {Counts.Missing} missing, {Counts.Skipped} skipped`
    )

    for _, v: string in Report.ProofLines(Summary) do
        table.insert(Lines, `Proof: {v}`)
    end

    table.insert(Lines, `Time: {Seconds(Summary.Seconds)}, seed {Info.Seed}`)

    return Lines
end

local function AddWrapped(Lines: { string }, Start: string, Names: { string }): ()
    local Line: string = Start

    for Index: number, v: string in Names do
        local Piece: string = Index < #Names and `{v},` or v

        if #Line + #Piece >= LineLimit and Index > 1 then
            table.insert(Lines, Line)
            Line = "   "
        end

        Line = `{Line} {Piece}`
    end

    table.insert(Lines, Line)
end

local function AddNames(Lines: { string }, Status: Types.Status, Records: { Types.Record }): ()
    local All: { string }, Categories: { string }, ByCategory: { [string]: { string } } = {}, {}, {}

    for _, v: Types.Record in Records do
        if v.Status ~= Status then
            continue
        end

        local Ran: number = v.Passed + v.Failed
        local Name: string = Ran > 0 and `{v.Name} {v.Passed}/{Ran}` or v.Name

        if not ByCategory[v.Category] then
            ByCategory[v.Category] = {}
            table.insert(Categories, v.Category)
        end

        table.insert(All, Name)
        table.insert(ByCategory[v.Category], Name)
    end

    if #All == 0 then
        return
    end

    local Short: string = `{Status}: {table.concat(All, ", ")}`

    table.insert(Lines, "")

    if #Short <= LineLimit then
        table.insert(Lines, Short)
        return
    end

    table.insert(Lines, `{Status} ({#All}):`)

    for _, v: string in Categories do
        AddWrapped(Lines, `  {v}:`, ByCategory[v])
    end
end

function Report.ConsoleLines(Records: { Types.Record }, Summary: Types.Summary, Info: Types.Info): { string }
    local Lines: { string } = Report.SummaryLines(Summary, Info)

    for _, v: Types.Status in Bad do
        AddNames(Lines, v, Records)
    end

    return Lines
end

function Report.FullText(Records: { Types.Record }, Summary: Types.Summary, Info: Types.Info): string
    local Lines: { string } = Report.SummaryLines(Summary, Info)

    for _, Status: Types.Status in Order do
        local Started: boolean = false

        for _, v: Types.Record in Records do
            if v.Status ~= Status then
                continue
            end

            if not Started then
                table.insert(Lines, "")
                table.insert(Lines, `----- {Status} -----`)
                Started = true
            end

            table.insert(Lines, "")

            for _, Line: string in Report.RecordLines(v) do
                table.insert(Lines, Line)
            end
        end
    end

    table.insert(Lines, "")
    table.insert(Lines, `Questions or a wrong result? https://{Links[1].Address} or https://{Links[2].Address}`)

    return table.concat(Lines, "\n")
end

return Report
