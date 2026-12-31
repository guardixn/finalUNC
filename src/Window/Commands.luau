local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local Commands = {}

function Commands.Copy(self: View, Read: () -> string, What: string): ()
    local Success: boolean, Text: string = pcall(Read)

    if not Success then
        self:Say(`Could not make the text: {tostring(Text)}`)
        return
    end

    local Called: boolean, Copied: boolean = pcall(self.Settings.Copy, Text)

    if Called and Copied == true then
        self:Say(`Copied {What}`)
        return
    end

    local Saved: string = self.SavedPath and ` Open workspace/{self.SavedPath} instead.` or ""

    self:Say(`Not copied, because this executor has no clipboard function that works.{Saved}`)
end

function Commands.CopySelected(self: View): ()
    local Record: Types.Record? = self.Selected

    if not Record then
        return
    end

    self:Copy(function(): string
        return self.Settings.RecordText(Record)
    end, Record.Name)
end

function Commands.CopyCase(self: View, Case: Types.CaseResult): ()
    local Record: Types.Record? = self.Selected

    if Record then
        self:Copy(function(): string
            return self.Settings.CaseText(Record, Case)
        end, Case.State == "Failed" and "this failed check" or "this check")
    end
end

function Commands.CopyFix(self: View): ()
    local Success: boolean, Text: string? = pcall(self.Settings.FixText)

    if Success and not Text then
        self:Say("Nothing failed, so there is nothing to fix")
        return
    end

    self:Copy(function(): string
        return Success and Text or error(Text, 0)
    end, "the failures as a prompt. Paste it into your AI")
end

function Commands.CopyLink(self: View): ()
    if not self:IsReady() then
        self:Say("Wait until the current run ends")
        return
    end

    local Success: boolean, Link: string? = pcall(self.Settings.Link)

    if Success and not Link then
        self:Say("No check ran, so there is no result to share")
        return
    end

    self:Copy(function(): string
        return Success and Link or error(Link, 0)
    end, "the link to your result")
end

function Commands.CopyVerifiedLink(self: View): ()
    if not self:IsReady() then
        self:Say("Wait until the current run ends")
        return
    end

    self:Say("The lobby checks your result")
    task.spawn(function(): ()
        local Success: boolean, Link: string?, Reason: string? = pcall(self.Settings.Verify)

        if self.IsDead then
            return
        end

        if not Success or not Link then
            self:Say(`No verified link: {Reason or Link}`)
            return
        end

        self:Copy(function(): string
            return Link
        end, "your verified link")
    end)
end

local function Report(self: View, Success: boolean, Started: unknown): ()
    if not Success then
        self:Say(`Could not start: {tostring(Started)}`)
    elseif not Started then
        self:Say("Wait until the current run ends")
    end
end

function Commands.Rerun(self: View, Records: { Types.Record }): ()
    if self.IsRunning then
        Report(self, true, false)
    else
        Report(self, pcall(self.Settings.Rerun, Records))
    end
end

function Commands.Restart(self: View, Choice: Types.Choice): ()
    local Spot: WindowTypes.Spot? = self.IsPlaced
            and {
                X = self.X,
                Y = self.Y,
                Width = self.Width,
                Height = self.Height,
            }
        or nil

    if self.IsRunning then
        Report(self, true, false)
    else
        Report(self, pcall(self.Settings.Restart, Choice, self.IsLenient, Spot))
    end
end

function Commands.RunFailures(self: View): ()
    local Failed: { Types.Record } = self.Catalog:Failures()

    if #Failed == 0 and not self.IsRunning then
        self:Say("No function failed, so there is nothing to run")
        return
    end

    self:Rerun(Failed)
end

return Commands
