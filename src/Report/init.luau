local Causes = require("@finalUNC/Report/Causes")
local Links = require("@finalUNC/Report/Links")
local Types = require("@finalUNC/Types")
local Wording = require("@finalUNC/Report/Wording")

local Report = {}

local function StepText(Case: Types.CaseResult, Start: string, Join: string): string?
    return Case.Steps and Start .. table.concat(Case.Steps, Join) or nil
end

local Order: { Types.Status } = { "Broken", "Partial", "Missing", "Skipped", "Working" }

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
        Add("Worked before it", StepText(Case, "\n- ", "\n- "))
        Add("Problem", Case.What)
        Add("Expected", Case.Expected)
        Add("Got", Case.Got)
        Add("Error", Case.Error)
        Add("How to fix", Case.Fix)
        Add("Fix first", Causes.Describe(Record))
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

    for _, v: Links.Link in Links.Of(Record) do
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

        if Case.Steps then
            table.insert(Lines, `    worked before it: {table.concat(Case.Steps, "; ")}`)
        end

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
        `{Record.Name} - {Record.Status} ({Record.Passed} of {Record.Passed + Record.Failed} checks passed, {Wording.Seconds(
            Record.Seconds
        )})`,
        `  what it does: {Record.Purpose}`,
        `  signature: {Record.Signature}`,
    }

    for _, v: Links.Link in Links.Of(Record) do
        if v.Name == "Documentation" and Record.Status ~= "Working" then
            table.insert(Lines, `  page: {v.Address}`)
        end
    end

    if Record.Reason then
        table.insert(Lines, `  reason: {Record.Reason}`)
    end

    if Record.Causes then
        table.insert(Lines, `  fix first: {Causes.Describe(Record)}`)
    end

    if Record.Blind then
        table.insert(Lines, `  not proven: {Record.Blind}`)
    end

    if Record.FoundAs and Record.FoundAs ~= Record.Name then
        table.insert(Lines, `  found under the other name {Record.FoundAs}`)
    end

    for _, v: Types.CaseResult in Record.Cases do
        for _, Line: string in v.IsLeftOut and {} or Report.CaseLines(v) do
            table.insert(Lines, `  {Line}`)
        end
    end

    return Lines
end

function Report.FullText(Records: { Types.Record }, Summary: Types.Summary, Info: Types.Info): string
    local Lines: { string } = Wording.SummaryLines(Summary, Info)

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
    table.insert(Lines, `Questions or a wrong result? https://{Links.All[1].Address} or https://{Links.All[2].Address}`)

    return table.concat(Lines, "\n")
end

return Report
