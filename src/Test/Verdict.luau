local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestBase

local Verdict = {}

local StopText: string = "finalUNC stopped this check"
local MostSteps: number, LongestText: number = 6, 40

function Verdict.Fail(self: Test, What: string, Expected: string, Got: string): never
    if not self.Failure and not self.SkipReason then
        self.Failure = {
            What = What,
            Expected = Expected,
            Got = Got,
        }
    end

    error(StopText, 0)
end

-- The last things that worked. After a failure they show how far the check came
function Verdict.Pass(self: Test, What: string, Got: unknown?): ()
    local Steps: { string }, Text: string = self.Steps, What

    if type(Got) == "number" or type(Got) == "string" and #Got <= LongestText then
        Text = `{What}: {Values.Describe(Got)}`
    end

    if self.LastStep == What then
        Steps[#Steps] = Text
        return
    end

    self.LastStep = What

    if #Steps == MostSteps then
        for Position: number = 2, MostSteps do
            Steps[Position - 1] = Steps[Position]
        end

        Steps[MostSteps] = Text
    else
        Steps[#Steps + 1] = Text
    end
end

function Verdict.Skip(self: Test, Reason: string): never
    if not self.Failure and not self.SkipReason then
        self.SkipReason = Reason
    end

    error(StopText, 0)
end

function Verdict.Unproven(self: Test, Reason: string): never
    self.NeedsLobby = not self.Failure and not self.SkipReason

    return self:Skip(Reason)
end

function Verdict.Note(self: Test, Text: string): ()
    self.Notes[#self.Notes + 1] = Text
end

function Verdict.StopIfDecided(self: Test): ()
    if self.Failure or self.SkipReason then
        error(StopText, 0)
    end
end

return Verdict
