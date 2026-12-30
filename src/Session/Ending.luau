local Causes = require("@finalUNC/Report/Causes")
local ConsoleText = require("@finalUNC/Report/ConsoleText")
local Flight = require("@finalUNC/Session/Flight")
local Scores = require("@finalUNC/Report/Scores")
local SessionTypes = require("@finalUNC/Session/Types")
local TestFiles = require("@finalUNC/Test/TestFiles")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

local Ending = {}

local Print: (...any) -> () = print
local FilesShown: number = 5

local function PrintLeftFiles(Files: { string }): ()
    if #Files == 0 then
        return
    end

    local Names: string = table.concat(Files, ", ", 1, math.min(#Files, FilesShown))
    local More: string = #Files > FilesShown and ` and {#Files - FilesShown} more that start with finalUNC-` or ""

    Print(
        `These test files stay in the workspace, because finalUNC could not prove that this executor deletes only the path that it gets: {Names}{More}`
    )
end

function Ending.Conclude(self: SessionTypes.Session, Seconds: number): ()
    Flight.Stop()

    local LeftFiles: { string }, Saved: string? = TestFiles.ClearAll(), nil
    local Summary: Types.Summary = Scores.Summarize(self.Records, Seconds, self.Problem)

    Causes.Find(self.Records)
    self.Summary = Summary
    self:Publish()

    if self.Options.Save then
        Saved = self:Save()
    end

    Print(table.concat(ConsoleText.Lines(self.Records, Summary, self.Info), "\n"))

    if Saved then
        local SavedPrompt: string? = self:SaveFixPrompt()

        Print(`The full report with details is in workspace/{Saved}`)

        if SavedPrompt then
            Print(`The failures as a prompt for an AI are in workspace/{SavedPrompt}`)
        end
    elseif self.Options.Save then
        Print(
            "The full report is not saved, because this executor cannot write a file that it can read again. Use Copy report in the window, or read shared.finalUNCResults"
        )
    end

    local Link: string? = self:Link()

    if Link then
        Print(`Share this result: {Link}`)
    end

    PrintLeftFiles(LeftFiles)
    self:Show("Finish", function(View: WindowTypes.View): ()
        View:Finish(Summary, Saved)
    end)
end

return Ending
