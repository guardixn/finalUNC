local Types = require("@finalUNC/Types")

type Test = Types.TestBase

local Verdict = {}

local StopText: string = "finalUNC stopped this check"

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
