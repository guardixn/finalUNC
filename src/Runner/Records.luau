local Types = require("@finalUNC/Types")

export type Details = {
    read What: string?,
    read Expected: string?,
    read Got: string?,
    read Error: string?,
    read Stack: string?,
    read Steps: { string }?,
    read Reason: string?,
    read NeedsLobby: boolean?,
    read IsLeftOut: boolean?,
}

local Records = {}

local function NewResult(Case: Types.Case): Types.CaseResult
    return {
        Name = Case.Name,
        Level = Case.Level or "Core",
        Expect = Case.Expect,
        Fix = Case.Fix,
        State = "Waiting",
        Notes = {},
        Seconds = 0,
    }
end

local function NewResults(Definition: Types.Definition): { Types.CaseResult }
    local Results: { Types.CaseResult } = {}

    for Position: number, v: Types.Case in Definition.Cases do
        Results[Position] = NewResult(v)
    end

    return Results
end

function Records.New(Definition: Types.Definition): Types.Record
    return {
        Name = Definition.Name,
        Category = Definition.Category,
        Tier = Definition.Tier,
        Purpose = Definition.Purpose,
        Signature = Definition.Signature,
        Blind = Definition.Blind,
        Status = "Waiting",
        Cases = NewResults(Definition),
        Passed = 0,
        Failed = 0,
        Skipped = 0,
        Credit = 0,
        Seconds = 0,
    }
end

function Records.Reset(Record: Types.Record, Definition: Types.Definition): ()
    Record.Purpose, Record.Signature, Record.Blind = Definition.Purpose, Definition.Signature, Definition.Blind
    Record.Status, Record.Cases = "Waiting", NewResults(Definition)
    Record.Passed, Record.Failed, Record.Skipped = 0, 0, 0
    Record.Credit, Record.Seconds = 0, 0
    Record.FoundAs, Record.Reason, Record.NeverReturns, Record.Causes = nil, nil, nil, nil
end

function Records.Settle(Result: Types.CaseResult, State: Types.State, Details: Details): ()
    Result.State = State
    Result.What, Result.Expected, Result.Got = Details.What, Details.Expected, Details.Got
    Result.Error, Result.Stack = Details.Error, Details.Stack
    Result.Steps, Result.Reason = Details.Steps, Details.Reason
    Result.NeedsLobby = Details.NeedsLobby
    Result.IsLeftOut = Details.IsLeftOut
end

function Records.SettleAll(Record: Types.Record, Status: Types.Status, State: Types.State, Reason: string): ()
    for _, v: Types.CaseResult in Record.Cases do
        Records.Settle(v, State, {
            Reason = Reason,
        })
    end

    Record.Status = Status
    Record.Reason = Reason
end

function Records.SettleMissing(Record: Types.Record, IsShown: boolean, Excuse: string?): ()
    local Status: Types.Status, Reason: string = "Missing", "this executor does not have this function"

    if Record.Tier == "Extra" then
        Reason = "this function is an extra and this executor does not have it. That does not change the score"

        if not IsShown then
            Status = "Skipped"
        end
    elseif Excuse then
        Records.SettleAll(Record, "Skipped", "Skipped", Excuse)
        Record.Skipped = #Record.Cases
        return
    end

    Records.SettleAll(Record, Status, "NotRun", Reason)
end

return Records
