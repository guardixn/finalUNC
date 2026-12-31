local Check = require("@finalUNC/Test/Check")
local Pace = require("@finalUNC/Runner/Pace")
local Records = require("@finalUNC/Runner/Records")
local RunnerTypes = require("@finalUNC/Runner/Types")
local Trial = require("@finalUNC/Runner/Trial")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local Checks = {}

local DefaultTimeout: number = 10
local MostTimeouts: number = 2
local OpenTests: { [Types.CaseResult]: Types.Test } = {}

local function RunCase(
    Definition: Types.Definition,
    Case: Types.Case,
    Result: Types.CaseResult,
    Target: any,
    FoundAs: string?
): boolean
    local Test: Types.Test = Check.New(Definition, Case, Target, FoundAs)
    local Limit: number = Case.Timeout or Definition.Timeout or DefaultTimeout
    local Started: number = os.clock()

    OpenTests[Result] = Test

    local Outcome: Trial.Outcome = Trial.Start(Case, Test, Limit)

    Result.Seconds = os.clock() - Started
    Result.Notes = Test.Notes
    Result.Uses = Test.Uses
    OpenTests[Result] = nil

    for _, v: string in Test:Release() do
        Test:Note(`cleanup had an error: {Trial.Tidy(v)}`)
    end

    if Outcome.IsUnclear then
        error("another check changed pcall or xpcall at the same time", 0)
    end

    Records.Settle(Result, Trial.Judge(Test, Outcome, Limit))

    return Outcome.IsLate
end

function Checks.IsOn(Options: RunnerTypes.Switches, Switch: Types.Switch): boolean
    if Switch == "Crash" then
        return Options.Crash
    elseif Switch == "Prompt" then
        return Options.Prompt
    end

    return Options.Teleport
end

function Checks.DescribeSwitch(OptIn: Types.Switch): string
    if OptIn == "Prompt" then
        return "off by default, because it opens a window that waits for your click. Set Prompt = true in shared.finalUNC to turn it on"
    end

    return `off by default. Set {OptIn} = true in shared.finalUNC, or start "Every single test" in the window`
end

local function OrderOf(Definition: Types.Definition): { number }
    local Order: { number }, Core: { number }, Strict: { number } = {}, {}, {}

    for Position: number, v: Types.Case in Definition.Cases do
        local List: { number } = v.Level == "Strict" and Strict or Core

        if Definition.Ordered or v.OptIn == "Prompt" then
            List = Order
        end

        List[#List + 1] = Position
    end

    for _, List: { number } in { Core, Strict } do
        for _, Position: number in Values.Shuffle(List) do
            Order[#Order + 1] = Position
        end
    end

    return Order
end

function Checks.Run(
    Definition: Types.Definition,
    Record: Types.Record,
    Target: any,
    Options: RunnerTypes.Switches,
    Listener: RunnerTypes.Listener
): ()
    local Timeouts: number = 0

    for _, Position: number in OrderOf(Definition) do
        local Case: Types.Case, Result: Types.CaseResult = Definition.Cases[Position], Record.Cases[Position]

        if Options.Lenient and Result.Level == "Strict" then
            Records.Settle(Result, "Skipped", {
                Reason = "an edge case, and a lenient run has only the core checks",
                IsLeftOut = true,
            })
            continue
        end

        if Timeouts >= MostTimeouts and not Options.All then
            Record.NeverReturns = true
            Records.Settle(Result, "Skipped", {
                Reason = `not run, because {MostTimeouts} other checks of this function never finished`,
            })
            continue
        end

        if Case.OptIn and not Checks.IsOn(Options, Case.OptIn) then
            Records.Settle(Result, "Skipped", {
                Reason = Checks.DescribeSwitch(Case.OptIn),
            })
            continue
        end

        Result.State = "Running"
        Listener.CaseStarted(Record, Result)
        Timeouts += RunCase(Definition, Case, Result, Target, Record.FoundAs) and 1 or 0
        Listener.CaseFinished(Record)
        Pace.Breathe()
    end
end

function Checks.Close(Record: Types.Record): ()
    for _, v: Types.CaseResult in Record.Cases do
        local Test: Types.Test? = OpenTests[v]

        if Test then
            Test:Release()
            OpenTests[v] = nil
        end
    end
end

return Checks
