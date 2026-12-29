local Report: {[string]: any} = {}

local Order: {string} = {"Broken", "Partial", "Missing", "Skipped", "Working"}

local LineLimit: number = 110

local Counted: {[string]: boolean} = {
    Working = true,
    Partial = true,
    Broken = true,
    Missing = true
}

local function Percent(Earned: number, Possible: number): number
    if Possible == 0 then
        return 0
    end

    return math.floor(Earned / Possible * 1000 + 1e-6) / 10
end

local function Seconds(Value: number): string
    return string.format("%.2fs", Value)
end

local function NeedsLobby(Record: any): boolean
    for _, v: any in Record.Cases or {} do
        if v.NeedsLobby then
            return true
        end
    end

    return false
end

function Report.Summarize(Records: {any}, Elapsed: number, Problem: string?): any
    local Earned: {[string]: number}, Possible: {[string]: number} = {}, {}
    local Counts: {[string]: number} = {
        Working = 0,
        Partial = 0,
        Broken = 0,
        Missing = 0,
        Skipped = 0
    }

    local ChecksPassed: number, ChecksRun: number = 0, 0
    local Protections: number, Unproven: number = 0, 0

    for _, v: any in Records do
        Protections += v.Tier == "Security" and 1 or 0
        Unproven += NeedsLobby(v) and 1 or 0

        if Counts[v.Status] then
            Counts[v.Status] += 1
        end

        ChecksPassed += v.Passed
        ChecksRun += v.Passed + v.Failed

        if Counted[v.Status] then
            Earned[v.Tier] = (Earned[v.Tier] or 0) + v.Credit
            Possible[v.Tier] = (Possible[v.Tier] or 0) + 1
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
        Unproven = Unproven,
        Problem = Problem,
        Counts = Counts,
        ChecksPassed = ChecksPassed,
        ChecksRun = ChecksRun,
        Functions = #Records,
        Seconds = Elapsed
    }
end

function Report.CaseLines(Case: any): {string}
    local Lines: {string} = {}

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

function Report.RecordLines(Record: any): {string}
    local Lines: {string} = {
        `{Record.Name} - {Record.Status} ({Record.Passed} of {Record.Passed + Record.Failed} checks passed, {Seconds(Record.Seconds)})`,
        `  what it does: {Record.Purpose}`,
        `  signature: {Record.Signature}`
    }

    if Record.Reason then
        table.insert(Lines, `  reason: {Record.Reason}`)
    end

    if Record.Blind then
        table.insert(Lines, `  not proven: {Record.Blind}`)
    end

    if Record.FoundAs and Record.FoundAs ~= Record.Name then
        table.insert(Lines, `  found under the other name {Record.FoundAs}`)
    end

    for _, v: any in Record.Cases do
        for _, Line: string in Report.CaseLines(v) do
            table.insert(Lines, `  {Line}`)
        end
    end

    return Lines
end

function Report.Distrust(Problem: string): string
    return `there is no score. finalUNC tests itself first, and {Problem}. This executor or another script changes how pcall, xpcall, task.spawn or another basic function works. Join the game again and run only finalUNC`
end

local function DescribeScore(Summary: any): string
    if Summary.Problem then
        return `Score: none, because the runner failed its own test: {Summary.Problem}`
    end

    return Summary.HasScore and `Score: {Summary.Score}%` or "Score: none, because no Standard or Extended function was tested"
end

function Report.DescribeProof(Summary: any): string
    if Summary.Unproven == 0 then
        return ""
    end

    local Subject: string = Summary.Unproven == 1 and "1 function needs" or `{Summary.Unproven} functions need`

    return `{Subject} the finalUNC lobby for the full proof. This does not change the score`
end

function Report.SummaryLines(Summary: any, Info: any): {string}
    local Counts: any = Summary.Counts
    local Lines: {string} = {
        `finalUNC {Info.Version}`,
        Info.ExecutorVersion ~= "" and `{Info.Executor} {Info.ExecutorVersion}` or Info.Executor,
        `Roblox {Info.Roblox}, {Info.Date}`,
        "",
        DescribeScore(Summary)
    }

    for _, v: string in {"Standard", "Extended"} do
        if Summary[`Has{v}`] then
            table.insert(Lines, `  {v}: {Summary[`{v}Score`]}%`)
        end
    end

    if Summary.Protections > 0 then
        local Score: string = Summary.HasSecurity and `{Summary.SecurityScore}%` or "none"

        table.insert(Lines, `  Security: {Score} ({Summary.ProtectionsTested} of {Summary.Protections} protections tested)`)
    end

    table.insert(Lines, `Checks: {Summary.ChecksPassed} of {Summary.ChecksRun} passed`)
    table.insert(Lines, `Functions: {Counts.Working} working, {Counts.Partial} partial, {Counts.Broken} broken, {Counts.Missing} missing, {Counts.Skipped} skipped`)

    if Summary.Unproven > 0 then
        table.insert(Lines, `Proof: {Report.DescribeProof(Summary)}`)
    end

    table.insert(Lines, `Time: {Seconds(Summary.Seconds)}, seed {Info.Seed}`)

    return Lines
end

local function AddWrapped(Lines: {string}, Start: string, Names: {string}): ()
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

local function AddNames(Lines: {string}, Status: string, Records: {any}): ()
    local All: {string}, Categories: {string}, ByCategory: {[string]: {string}} = {}, {}, {}

    for _, v: any in Records do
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

function Report.ConsoleLines(Records: {any}, Summary: any, Info: any): {string}
    local Lines: {string} = Report.SummaryLines(Summary, Info)

    for _, v: string in {"Broken", "Partial", "Missing"} do
        AddNames(Lines, v, Records)
    end

    return Lines
end

function Report.FullText(Records: {any}, Summary: any, Info: any): string
    local Lines: {string} = Report.SummaryLines(Summary, Info)

    for _, Status: string in Order do
        local Started: boolean = false

        for _, v: any in Records do
            if v.Status ~= Status then
                continue
            end

            if not Started then
                table.insert(Lines, "")
                table.insert(Lines, `==== {string.upper(Status)} ====`)
                Started = true
            end

            table.insert(Lines, "")

            for _, Line: string in Report.RecordLines(v) do
                table.insert(Lines, Line)
            end
        end
    end

    return table.concat(Lines, "\n")
end

return Report