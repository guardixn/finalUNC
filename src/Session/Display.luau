local Env = require("@finalUNC/Shared/Env")
local Report = require("@finalUNC/Report")
local Safe = require("@finalUNC/Shared/Safe")
local SessionTypes = require("@finalUNC/Session/Types")
local Types = require("@finalUNC/Types")
local Window = require("@finalUNC/Window")
local WindowTypes = require("@finalUNC/Window/Types")

local Display = {}

local Warn: (...any) -> () = warn

function Display.CopyText(Text: string): boolean
    local Copy: any = (Env.Find("setclipboard")) or Env.Resolve("setrbxclipboard")

    return type(Copy) == "function" and (Safe.Call(Copy, Text))
end

function Display.OpenWindow(self: SessionTypes.Session, Restart: SessionTypes.Restart, Spot: WindowTypes.Spot?): ()
    local Success: boolean, Problem: unknown = Safe.Try(function(): ()
        self.View = Window.New({
            Info = self.Info,
            Records = self.Records,
            Copy = Display.CopyText,
            FullText = function(): string
                return self:FullText()
            end,
            RecordText = function(Record: Types.Record): string
                return table.concat(Report.RecordLines(Record), "\n")
            end,
            CaseText = function(Record: Types.Record, Case: Types.CaseResult): string
                return Report.CaseText(Record, Case, self.Info)
            end,
            FixText = function(): string?
                return self:FixText()
            end,
            Link = function(): string?
                return self:Link()
            end,
            Verify = function(): (string?, string?)
                return self:Verify()
            end,
            Rerun = function(Records: { Types.Record }): boolean
                return self:Rerun(Records)
            end,
            Restart = Restart,
            IsLenient = self.Options.Lenient,
            Spot = Spot,
        })
    end)

    if not Success then
        Warn(`finalUNC could not make its window: {tostring(Problem)}`)
    end
end

function Display.Show(self: SessionTypes.Session, Name: string, Action: (WindowTypes.View) -> ()): ()
    local View: WindowTypes.View? = self.View

    if not View then
        return
    end

    local Success: boolean, Problem: unknown = Safe.Try(function(): ()
        Action(View)
    end)

    if not Success and Safe.IsHealthy() then
        Warn(`finalUNC closed its window, because {Name} had an error: {tostring(Problem)}`)
        pcall(View.Destroy, View)
        self.View = nil
    end
end

function Display.Notice(self: SessionTypes.Session, Text: string): ()
    Warn(`finalUNC: {Text}`)
    self:Show("Notice", function(View: WindowTypes.View): ()
        View:Notice(Text)
    end)
end

return Display
