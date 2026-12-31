local Env = require("@finalUNC/Shared/Env")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Verdict = require("@finalUNC/Test/Verdict")

type Test = Types.TestBase
local Describe: (unknown) -> string = Values.Describe

local Calls = {}

local function ReadRejection(self: Test, What: string, Success: boolean, ...: any): any
    Verdict.StopIfDecided(self)

    if Success then
        local HasResult: boolean = select("#", ...) > 0

        self:Fail(
            What,
            "an error",
            HasResult and `no error, and it returned {Describe((...))}` or "no error and no return value"
        )
    end

    Verdict.Pass(self, `{What} raised an error, as it should`)

    return (...)
end

function Calls.Rejects(self: Test, What: string, Action: (...any) -> ...any, ...: any): any
    self.Asserts += 1

    if not Env.IsCallable(Action) then
        self:Fail(What, "a function to call", Describe(Action))
    end

    return ReadRejection(self, What, pcall(Action, ...))
end

local function ReadResults(self: Test, What: string, Success: boolean, ...: any): ...any
    Verdict.StopIfDecided(self)

    if not Success then
        self:Fail(What, "no error", `the error {Describe((...))}`)
    end

    Verdict.Pass(self, What)

    return ...
end

function Calls.Runs(self: Test, What: string, Action: (...any) -> ...any, ...: any): ...any
    self.Asserts += 1

    return ReadResults(self, What, pcall(Action, ...))
end

function Calls.Try(self: Test, Action: (...any) -> ...any, ...: any): (boolean, ...any)
    self.Asserts += 1

    return pcall(Action, ...)
end

function Calls.GivesNone(self: Test, What: string, Action: (...any) -> ...any, ...: any): ()
    local Success: boolean, Result: any = pcall(Action, ...)

    if not Success then
        Result = nil
    end

    Verdict.StopIfDecided(self)
    self:Equal(Result, nil, `the result of {What} (an error is also correct)`)
end

return Calls
