local Records = require("@finalUNC/Runner/Records")
local Safe = require("@finalUNC/Shared/Safe")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

export type Outcome = {
    HasBegun: boolean,
    IsFinished: boolean,
    WasKilled: boolean,
    IsLate: boolean,
    IsUnclear: boolean,
    Success: boolean,
    Problem: unknown,
    Stack: string,
}

local Trial = {}

function Trial.Tidy(Problem: unknown): string
    local Text: string = type(Problem) == "string" and Problem or Values.Describe(Problem)

    return (string.gsub(Text, '^%[string ".-"%]:(%d+): ', "line %1: "))
end

function Trial.Start(Case: Types.Case, Test: Types.Test, Limit: number): Outcome
    local Outcome: Outcome = {
        HasBegun = false,
        IsFinished = false,
        WasKilled = false,
        IsLate = false,
        IsUnclear = false,
        Success = false,
        Problem = nil,
        Stack = "",
    }

    local Thread: thread = Safe.Spawn(function(): ()
        Outcome.Success, Outcome.Problem, Outcome.Stack = Safe.Try(function(): ()
            Outcome.HasBegun = true
            Case.Run(Test)
        end)
        Outcome.IsFinished = true
    end)

    Safe.Wait(Limit, function(): boolean
        return Outcome.IsFinished or coroutine.status(Thread) == "dead"
    end)

    Outcome.WasKilled = not Outcome.IsFinished and coroutine.status(Thread) == "dead"
    Outcome.IsLate = not Outcome.IsFinished and not Outcome.WasKilled
    Outcome.IsUnclear = (Outcome.WasKilled or not Outcome.HasBegun) and not Safe.IsHealthy()

    if Outcome.IsLate then
        pcall(task.cancel, Thread)
    end

    return Outcome
end

local function Decide(Test: Types.Test, Outcome: Outcome, Limit: number): (Types.State, Records.Details)
    if Test.Failure then
        return "Failed",
            {
                What = Test.Failure.What,
                Expected = Test.Failure.Expected,
                Got = Test.Failure.Got,
            }
    end

    if Test.SkipReason then
        return "Skipped", {
            Reason = Test.SkipReason,
            NeedsLobby = Test.NeedsLobby,
        }
    end

    if not Outcome.HasBegun then
        return "Failed",
            {
                What = "the check did not start",
                Expected = "pcall, xpcall and task.spawn call each function that they get",
                Got = "a function that never ran",
            }
    end

    if Outcome.IsLate then
        return "Failed",
            {
                What = "the check did not finish",
                Expected = `a result in less than {Limit} seconds`,
                Got = "no result, because a call never returned",
            }
    end

    if Outcome.WasKilled then
        return "Failed",
            {
                What = "the thread of the check was killed",
                Expected = "a normal return or a normal Luau error",
                Got = "a dead thread, with an error that pcall could not catch",
            }
    end

    if not Outcome.Success then
        return "Failed",
            {
                What = "the check stopped with an error",
                Expected = Test.Case.Expect,
                Got = "an unexpected error",
                Error = Trial.Tidy(Outcome.Problem),
                Stack = Outcome.Stack,
            }
    end

    if Test.Asserts == 0 then
        return "Skipped", {
            Reason = "this check made no assertion, so it proves nothing",
        }
    end

    return "Passed", {}
end

function Trial.Judge(Test: Types.Test, Outcome: Outcome, Limit: number): (Types.State, Records.Details)
    local State: Types.State, Details: any = Decide(Test, Outcome, Limit)

    if State == "Failed" and #Test.Steps > 0 then
        Details.Steps = Test.Steps
    end

    return State, Details
end

return Trial
