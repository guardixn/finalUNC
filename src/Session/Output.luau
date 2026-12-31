local Env = require("@finalUNC/Shared/Env")
local FixPrompt = require("@finalUNC/Report/FixPrompt")
local Flight = require("@finalUNC/Session/Flight")
local Report = require("@finalUNC/Report")
local Safe = require("@finalUNC/Shared/Safe")
local Scores = require("@finalUNC/Report/Scores")
local SessionTypes = require("@finalUNC/Session/Types")
local ShareLink = require("@finalUNC/Report/ShareLink")
local Types = require("@finalUNC/Types")
local VerifiedLink = require("@finalUNC/Report/VerifiedLink")

local Output = {}

local FixPath: string = "finalUNC/finalUNC-fix-prompt.md"

function Output.ReadDate(Format: string): string
    local Success: boolean, Text: unknown = pcall(function(): string
        return os.date(Format)
    end)

    return Success and type(Text) == "string" and Text or tostring(os.time())
end

function Output.FullText(self: SessionTypes.Session): string
    return Report.FullText(self.Records, self.Summary or Scores.Summarize(self.Records, 0), self.Info)
end

function Output.FixText(self: SessionTypes.Session): string?
    return FixPrompt.Write(self.Records, self.Info, self.Options)
end

function Output.Link(self: SessionTypes.Session): string?
    return self.Summary and ShareLink.Write(self.Definitions, self.Records, self.Info, self.Summary)
end

function Output.Verify(self: SessionTypes.Session): (string?, string?)
    local Link: string? = self:Link()

    if not Link then
        return nil, "No check ran, so there is no result to save"
    end

    return VerifiedLink.Save(Link)
end

function Output.Publish(self: SessionTypes.Session): ()
    local Functions: { [string]: Types.Record } = {}

    for _, v: Types.Record in self.Records do
        Functions[v.Name] = v
    end

    shared.finalUNCResults = {
        Version = self.Info.Version,
        Executor = self.Info.Executor,
        ExecutorVersion = self.Info.ExecutorVersion,
        Date = self.Info.Date,
        Summary = self.Summary,
        Link = self:Link(),
        Functions = Functions,
    }
end

local function IsSaved(Path: string, Text: string): boolean
    local CanRead: boolean, Saved: unknown = Safe.Call(Env.Resolve("readfile"), Path)

    if CanRead and type(Saved) == "string" then
        return #Saved >= #Text
    end

    local CanAsk: boolean, Found: unknown = Safe.Call(Env.Resolve("isfile"), Path)

    return CanAsk and Found == true
end

function Output.Save(self: SessionTypes.Session): string?
    local Path: string, Text: string =
        `finalUNC/finalUNC-results-{Output.ReadDate("%Y-%m-%d-%H%M%S")}.txt`, self:FullText()

    if not Flight.PrepareFolder() or not Safe.Call(Env.Resolve("writefile"), Path, Text) then
        return nil
    end

    return IsSaved(Path, Text) and Path or nil
end

function Output.SaveFixPrompt(self: SessionTypes.Session): string?
    local Text: string? = self:FixText()

    if not Text then
        local CanAsk: boolean, Found: unknown = Safe.Call(Env.Resolve("isfile"), FixPath)

        if CanAsk and Found == true then
            Safe.Call(Env.Resolve("writefile"), FixPath, "Nothing failed in the last run of finalUNC.\n")
        end

        return nil
    end

    if not Safe.Call(Env.Resolve("writefile"), FixPath, Text) then
        return nil
    end

    return IsSaved(FixPath, Text) and FixPath or nil
end

return Output
