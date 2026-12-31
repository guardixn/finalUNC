local Causes = require("@finalUNC/Report/Causes")
local Env = require("@finalUNC/Shared/Env")
local Links = require("@finalUNC/Report/Links")
local Types = require("@finalUNC/Types")

local FixPrompt = {}

local LongestText: number = 120000
local MostNames: number = 40

local Statuses: { Types.Status } = { "Broken", "Partial", "Missing" }
local Tiers: { Types.Tier } = { "Standard", "Security", "Custom", "Extra" }

local Steps: { string } = {
    "Find the function in the source and read how it works now. Then change it.",
    'Go from top to bottom. "Fix first" names a broken function that the failed checks of another one use, so its failures can go away on their own.',
    "Fix the real behavior. Do not return the expected value for these inputs only, do not detect finalUNC, and do not remove a function to hide its failure. Names, numbers and orders are random in each run.",
    '"How to fix" is advice from the test. If the source shows another cause, trust the source.',
    "Keep the checks that pass. They are listed under each function.",
    "At the end, list for each function the cause, the file and the change. Say which ones you could not fix or could not test.",
}

local function Flat(Value: string?): string
    return (string.gsub(Value or "", "%s*\n%s*", " "))
end

local function ToRaw(Address: string): string
    return (string.gsub(Address, "^https://github%.com/(.-)/blob/", "https://raw.githubusercontent.com/%1/"))
end

function FixPrompt.Failures(Records: { Types.Record }): { Types.Record }
    local Found: { Types.Record } = {}

    for _, Status: Types.Status in Statuses do
        for _, Tier: Types.Tier in Tiers do
            if Status == "Missing" and Tier == "Extra" then
                continue
            end

            for _, HasCause: boolean in { false, true } do
                for _, v: Types.Record in Records do
                    if v.Status == Status and v.Tier == Tier and (v.Causes ~= nil) == HasCause then
                        Found[#Found + 1] = v
                    end
                end
            end
        end
    end

    return Found
end

local function DescribeRun(Failures: { Types.Record }, Options: Types.Options): string
    local Lines: { string }, Names: { string } = {}, {}

    for _, v: Types.Record in Failures do
        if v.Tier ~= "Custom" then
            table.insert(Names, `"{v.Name}"`)
        end
    end

    if #Names > 0 and #Names <= MostNames then
        table.insert(Lines, `    Only = \{{table.concat(Names, ", ")}},`)
    elseif Options.Standard then
        table.insert(Lines, "    Standard = true,")
    end

    if Options.Lenient then
        table.insert(Lines, "    Lenient = true,")
    end

    if Options.Crash then
        table.insert(Lines, "    Crash = true,")
    end

    if Options.Prompt then
        table.insert(Lines, "    Prompt = true,")
    end

    if #Lines == 0 then
        return Links.LoadLine
    end

    return `shared.finalUNC = \{\n{table.concat(Lines, "\n")}\n}\n\n{Links.LoadLine}`
end

local function AddFailedCheck(Lines: { string }, Case: Types.CaseResult): ()
    table.insert(Lines, "")
    table.insert(Lines, `### {Case.Level == "Core" and "Core check" or "Edge case"} failed: {Case.Name}`)
    table.insert(Lines, "")

    if Case.Steps then
        table.insert(Lines, `- Worked before it: {Flat(table.concat(Case.Steps, "; "))}`)
    end

    table.insert(Lines, `- Problem: {Flat(Case.What)}`)
    table.insert(Lines, `- Expected: {Flat(Case.Expected)}`)
    table.insert(Lines, `- Got: {Flat(Case.Got)}`)

    if Case.Error then
        table.insert(Lines, `- Error: {Flat(Case.Error)}`)
    end

    for _, v: string in Case.Notes do
        table.insert(Lines, `- Note: {Flat(v)}`)
    end

    table.insert(Lines, `- How to fix: {Flat(Case.Fix)}`)
end

local function AddChecks(Lines: { string }, Record: Types.Record): ()
    local Passed: { string } = {}

    if Record.Status == "Missing" then
        table.insert(Lines, "")
        table.insert(Lines, "The executor does not have this function. It must do this:")
        table.insert(Lines, "")
    end

    for _, v: Types.CaseResult in Record.Cases do
        if v.State == "Failed" then
            AddFailedCheck(Lines, v)
        elseif v.State == "Passed" then
            table.insert(Passed, v.Name)
        elseif Record.Status == "Missing" then
            table.insert(Lines, `- {v.Name}. Expected: {Flat(v.Expect)}. How to build it: {Flat(v.Fix)}`)
        end
    end

    if #Passed > 0 then
        table.insert(Lines, "")
        table.insert(Lines, `These checks pass, keep them working: {table.concat(Passed, "; ")}`)
    end
end

local function DescribeRecord(Record: Types.Record, Position: number): string
    local Status: string = string.lower(Record.Status)
    local Lines: { string }, Others: { string } = {}, {}

    if Record.Passed + Record.Failed > 0 then
        Status = `{Status}, {Record.Passed} of {Record.Passed + Record.Failed} checks passed`
    end

    for _, v: string in Env.NamesOf(Record.Name) do
        if v ~= Record.Name then
            table.insert(Others, `\`{v}\``)
        end
    end

    table.insert(Lines, `## {Position}. {Record.Name} ({Status})`)
    table.insert(Lines, "")
    table.insert(Lines, `{Flat(Record.Purpose)}.`)
    table.insert(Lines, "")
    table.insert(Lines, `- Signature: \`{Flat(Record.Signature)}\``)

    if #Others > 0 then
        table.insert(Lines, `- Other names: {table.concat(Others, ", ")}`)
    end

    if Record.Reason then
        table.insert(Lines, `- Reason: {Flat(Record.Reason)}`)
    end

    if Record.Causes then
        table.insert(Lines, `- Fix first: {Causes.Describe(Record)}`)
    end

    for _, v: Links.Link in Links.Of(Record) do
        table.insert(Lines, `- {v.Name}: {ToRaw(v.Address)}`)
    end

    AddChecks(Lines, Record)

    return table.concat(Lines, "\n")
end

function FixPrompt.Write(Records: { Types.Record }, Info: Types.Info, Options: Types.Options): string?
    local Failures: { Types.Record } = FixPrompt.Failures(Records)
    local Parts: { string }, Left: { string }, Length: number = {}, {}, 0

    if #Failures == 0 then
        return nil
    end

    local Executor: string = Info.ExecutorVersion ~= "" and `{Info.Executor} {Info.ExecutorVersion}` or Info.Executor
    local Count: string = `{#Failures} of {#Records} functions {#Failures == 1 and "has" or "have"} a problem`
    local Rules: { string } = {}

    table.insert(Parts, "# Fix the failed functions of my Roblox executor")
    table.insert(
        Parts,
        `finalUNC {Info.Version} tested my executor ({Executor}) on Roblox {Info.Roblox}, and {Count}. Read the reason of each failure below, find its cause in the source code of my executor, and fix all of them.`
    )

    for Position: number, v: string in Steps do
        Rules[Position] = `{Position}. {v}`
    end

    table.insert(Parts, `How to work:\n\n{table.concat(Rules, "\n")}`)

    table.insert(
        Parts,
        `Run this in the executor to test again:\n\n\`\`\`lua\n{DescribeRun(Failures, Options)}\n\`\`\``
    )

    for Position: number, v: Types.Record in Failures do
        local Text: string = DescribeRecord(v, Position)

        if Length > 0 and Length + #Text > LongestText then
            table.insert(Left, v.Name)
            continue
        end

        Length += #Text
        table.insert(Parts, Text)
    end

    if #Left > 0 then
        table.insert(
            Parts,
            `## {#Left} more\n\nThe text would be too long with these functions: {table.concat(Left, ", ")}. Fix the ones above first. Then run finalUNC again and copy the new text.`
        )
    end

    return table.concat(Parts, "\n\n") .. "\n"
end

return FixPrompt
