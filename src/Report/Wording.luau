local Types = require("@finalUNC/Types")

local Wording = {}

function Wording.Seconds(Value: number): string
    return string.format("%.2fs", Value)
end

function Wording.Distrust(Problem: string): string
    return `there is no score. finalUNC tests itself first, and {Problem}. This executor or another script changes how pcall, xpcall, task.spawn or another basic function works. Join the game again and run only finalUNC`
end

local function DescribeScore(Summary: Types.Summary): string
    if Summary.Problem then
        return `Score: none, because the runner failed its own test: {Summary.Problem}`
    end

    if not Summary.HasScore then
        return "Score: none, because no Standard function was tested"
    end

    return `Score: {Summary.Score}% ({Summary.IsLenient and "lenient, without the edge cases" or "strict"})`
end

local function CountNeeds(Count: number): string
    return Count == 1 and "1 function needs" or `{Count} functions need`
end

function Wording.ProofLines(Summary: Types.Summary): { string }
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

function Wording.SummaryLines(Summary: Types.Summary, Info: Types.Info): { string }
    local Counts: Types.Counts = Summary.Counts
    local Lines: { string } = {
        `finalUNC {Info.Version}`,
        Info.ExecutorVersion ~= "" and `{Info.Executor} {Info.ExecutorVersion}` or Info.Executor,
        `Roblox {Info.Roblox}, {Info.Date}`,
        "",
        DescribeScore(Summary),
    }

    if Summary.HasScore and not Summary.IsLenient then
        table.insert(Lines, `  Lenient: {Summary.LenientScore}% (without the edge cases)`)
    end

    if Summary.Protections > 0 then
        local Score: string = Summary.HasSecurity and `{Summary.SecurityScore}%` or "none"

        table.insert(
            Lines,
            `  Security: {Score} ({Summary.ProtectionsTested} of {Summary.Protections} protections tested)`
        )
    end

    if Summary.ExtrasFound > 0 then
        table.insert(Lines, `  Extras: {Summary.ExtrasWorking} of {Summary.ExtrasFound} work (not in the score)`)
    end

    table.insert(Lines, `Checks: {Summary.ChecksPassed} of {Summary.ChecksRun} passed`)
    table.insert(
        Lines,
        `Functions: {Counts.Working} working, {Counts.Partial} partial, {Counts.Broken} broken, {Counts.Missing} missing, {Counts.Skipped} skipped`
    )

    for _, v: string in Wording.ProofLines(Summary) do
        table.insert(Lines, `Proof: {v}`)
    end

    table.insert(Lines, `Time: {Wording.Seconds(Summary.Seconds)}, seed {Info.Seed}`)

    return Lines
end

return Wording
