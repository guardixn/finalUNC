local Types = require("@finalUNC/Types")

local Grading = {}

local function FirstReason(Record: Types.Record): string
    for _, v: Types.CaseResult in Record.Cases do
        if v.State == "Skipped" and v.Reason then
            return v.Reason
        end
    end

    return "no check could run"
end

function Grading.Grade(Record: Types.Record): ()
    local CoreRan: boolean, CoreFailed: boolean = false, Record.NeverReturns == true

    Record.Passed, Record.Failed, Record.Skipped = 0, 0, 0

    for _, v: Types.CaseResult in Record.Cases do
        if v.State == "Skipped" then
            Record.Skipped += 1
            continue
        end

        local IsCore: boolean = v.Level == "Core"

        CoreRan = CoreRan or IsCore

        if v.State == "Passed" then
            Record.Passed += 1
        else
            Record.Failed += 1
            CoreFailed = CoreFailed or IsCore
        end
    end

    Record.Credit = 0

    if CoreFailed then
        Record.Status = "Broken"
        return
    end

    if not CoreRan then
        Record.Status, Record.Reason = "Skipped", FirstReason(Record)

        if Record.Failed > 0 then
            Record.Status = "Partial"
            Record.Reason = `not in the score, because no core check has a result: {Record.Reason}`
        end

        return
    end

    Record.Status = "Working"
    Record.Credit = Record.Passed / (Record.Passed + Record.Failed)

    if Record.Failed > 0 then
        Record.Status = "Partial"
    end
end

return Grading
