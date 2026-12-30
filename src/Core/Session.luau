local Env = require("@finalUNC/Core/Env")
local FixPrompt = require("@finalUNC/Core/FixPrompt")
local Flight = require("@finalUNC/Core/Flight")
local Report = require("@finalUNC/Core/Report")
local Runner = require("@finalUNC/Core/Runner")
local SelfTest = require("@finalUNC/Core/SelfTest")
local Settings = require("@finalUNC/Core/Settings")
local ShareLink = require("@finalUNC/Core/ShareLink")
local Teleport = require("@finalUNC/Support/Teleport")
local TestFiles = require("@finalUNC/Core/TestFiles")
local Types = require("@finalUNC/Types")
local Version = require("@finalUNC/Version")
local Window = require("@finalUNC/Core/Window/Window")
local WindowTypes = require("@finalUNC/Core/Window/Types")

export type Session = {
    Options: Types.Options,
    Usual: Types.Options,
    Definitions: { Types.Definition },
    JobOf: { [Types.Record]: Types.Job },
    Records: { Types.Record },
    Done: number,
    Total: number,
    Info: Types.Info,
    View: WindowTypes.View?,
    Summary: Types.Summary?,
    Problem: string?,

    read OpenWindow: (self: Session) -> (),
    read Show: (self: Session, Name: string, Action: (WindowTypes.View) -> ()) -> (),
    read Notice: (self: Session, Text: string) -> (),
    read Started: (self: Session, Record: Types.Record) -> (),
    read CaseStarted: (self: Session, Record: Types.Record, Case: Types.CaseResult) -> (),
    read CaseFinished: (self: Session, Record: Types.Record) -> (),
    read Finished: (self: Session, Record: Types.Record) -> (),
    read FullText: (self: Session) -> string,
    read FixText: (self: Session) -> string?,
    read Link: (self: Session) -> string?,
    read Publish: (self: Session) -> (),
    read Save: (self: Session) -> string?,
    read SaveFixPrompt: (self: Session) -> string?,
    read Conclude: (self: Session, Seconds: number) -> (),
    read Run: (self: Session, Jobs: { Types.Job }) -> (),
    read Rerun: (self: Session, Records: { Types.Record }, Choice: Types.Choice) -> boolean,
    read Teleport: (self: Session) -> (),
}

local Session = {}

local Print: (...any) -> (), Warn: (...any) -> () = print, warn
local StaleAfter: number = 180
local FilesShown: number = 5
local FixPath: string = "finalUNC/finalUNC-fix-prompt.md"

function Session.IsRunning(): boolean
    local Last: unknown = shared.finalUNCRunning

    return type(Last) == "number" and os.clock() - Last < StaleAfter
end

local function KeepRunning(): ()
    shared.finalUNCRunning = os.clock()
end

local function ReadDate(Format: string): string
    local Success: boolean, Text: unknown = pcall(function(): string
        return os.date(Format)
    end)

    return Success and type(Text) == "string" and Text or tostring(os.time())
end

local function CopyText(Text: string): boolean
    local Copy: any = (Env.Find("setclipboard")) or Env.Resolve("setrbxclipboard")

    return type(Copy) == "function" and (Env.Call(Copy, Text))
end

function Session.OpenWindow(self: Session): ()
    local Success: boolean, Problem: unknown = Env.Try(function(): ()
        self.View = Window.New({
            Info = self.Info,
            Records = self.Records,
            Copy = CopyText,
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
            Rerun = function(Records: { Types.Record }, Choice: Types.Choice): boolean
                return self:Rerun(Records, Choice)
            end,
        })
    end)

    if not Success then
        Warn(`finalUNC could not make its window: {tostring(Problem)}`)
    end
end

function Session.Show(self: Session, Name: string, Action: (WindowTypes.View) -> ()): ()
    local View: WindowTypes.View? = self.View

    if not View then
        return
    end

    local Success: boolean, Problem: unknown = Env.Try(function(): ()
        Action(View)
    end)

    if not Success and Env.IsHealthy() then
        Warn(`finalUNC closed its window, because {Name} had an error: {tostring(Problem)}`)
        pcall(View.Destroy, View)
        self.View = nil
    end
end

function Session.Notice(self: Session, Text: string): ()
    Warn(`finalUNC: {Text}`)
    self:Show("Notice", function(View: WindowTypes.View): ()
        View:Notice(Text)
    end)
end

function Session.Started(self: Session, Record: Types.Record): ()
    KeepRunning()
    Flight.Mark(Record.Name, "")
    self:Show("Update", function(View: WindowTypes.View): ()
        View:Update(Record)
        View:Progress(self.Done, self.Total)
    end)
end

function Session.CaseStarted(self: Session, Record: Types.Record, Case: Types.CaseResult): ()
    self:Show("Testing", function(View: WindowTypes.View): ()
        View:Testing(Record, Case)
    end)

    if self.Options.Debug or self.Options.Crash then
        Flight.Mark(Record.Name, Case.Name)
    end
end

function Session.CaseFinished(self: Session, Record: Types.Record): ()
    KeepRunning()
    self:Show("Update", function(View: WindowTypes.View): ()
        View:Update(Record)
    end)
end

function Session.Finished(self: Session, Record: Types.Record): ()
    self.Done += 1
    Flight.Clear(Record.Name)
    self:Show("Update", function(View: WindowTypes.View): ()
        View:Update(Record)
        View:Progress(self.Done, self.Total)
    end)
end

function Session.FullText(self: Session): string
    return Report.FullText(self.Records, self.Summary or Report.Summarize(self.Records, 0), self.Info)
end

function Session.FixText(self: Session): string?
    return FixPrompt.Write(self.Records, self.Info, self.Options)
end

function Session.Link(self: Session): string?
    return self.Summary and ShareLink.Write(self.Definitions, self.Records, self.Info, self.Summary)
end

function Session.Publish(self: Session): ()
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
    local CanRead: boolean, Saved: unknown = Env.Call(Env.Resolve("readfile"), Path)

    if CanRead and type(Saved) == "string" then
        return #Saved >= #Text
    end

    local CanAsk: boolean, Found: unknown = Env.Call(Env.Resolve("isfile"), Path)

    return CanAsk and Found == true
end

function Session.Save(self: Session): string?
    local Path: string, Text: string = `finalUNC/finalUNC-results-{ReadDate("%Y-%m-%d-%H%M%S")}.txt`, self:FullText()

    if not Flight.PrepareFolder() or not Env.Call(Env.Resolve("writefile"), Path, Text) then
        return nil
    end

    return IsSaved(Path, Text) and Path or nil
end

function Session.SaveFixPrompt(self: Session): string?
    local Text: string? = self:FixText()

    if not Text then
        local CanAsk: boolean, Found: unknown = Env.Call(Env.Resolve("isfile"), FixPath)

        if CanAsk and Found == true then
            Env.Call(Env.Resolve("writefile"), FixPath, "Nothing failed in the last run of finalUNC.\n")
        end

        return nil
    end

    if not Env.Call(Env.Resolve("writefile"), FixPath, Text) then
        return nil
    end

    return IsSaved(FixPath, Text) and FixPath or nil
end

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

function Session.Conclude(self: Session, Seconds: number): ()
    Flight.Stop()

    local LeftFiles: { string }, Saved: string? = TestFiles.ClearAll(), nil
    local Summary: Types.Summary = Report.Summarize(self.Records, Seconds, self.Problem)

    Report.FindCauses(self.Records)
    self.Summary = Summary
    self:Publish()

    if self.Options.Save then
        Saved = self:Save()
    end

    Print(table.concat(Report.ConsoleLines(self.Records, Summary, self.Info), "\n"))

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

local function NewListener(self: Session): Runner.Listener
    return {
        Started = function(Record: Types.Record): ()
            self:Started(Record)
        end,
        CaseStarted = function(Record: Types.Record, Case: Types.CaseResult): ()
            self:CaseStarted(Record, Case)
        end,
        CaseFinished = function(Record: Types.Record): ()
            self:CaseFinished(Record)
        end,
        Finished = function(Record: Types.Record): ()
            self:Finished(Record)
        end,
    }
end

function Session.Run(self: Session, Jobs: { Types.Job }): ()
    local Started: number = os.clock()

    self.Done, self.Total = 0, #Jobs
    self.Problem = SelfTest.FindProblem()

    local HasRun: boolean, RunProblem: unknown = Env.Try(function(): ()
        if self.Problem then
            self:Notice(Report.Distrust(self.Problem))
            Runner.Refuse(Jobs, "not run, because the runner failed its own test")
        else
            Runner.Run(Jobs, self.Options, NewListener(self))
        end
    end)

    if not HasRun then
        Warn(`finalUNC had an internal error: {tostring(RunProblem)}`)
    end

    local Seconds: number = os.clock() - Started
    local Success: boolean, Problem: unknown, Stack: string = Env.Try(function(): ()
        self:Conclude(Seconds)
    end)

    if not Success then
        Warn(`finalUNC could not finish its report: {tostring(Problem)}\n{Stack}`)
        self:Show("Finish", function(View: WindowTypes.View): ()
            View:Finish(Report.Summarize(self.Records, Seconds, self.Problem), nil)
        end)
    end

    shared.finalUNCRunning = nil
end

function Session.Teleport(self: Session): ()
    local function Launch(): ()
        local Success: boolean, Started: boolean, Reason: string = pcall(Teleport.Launch)

        if not Success then
            Warn(`finalUNC could not start the teleport check: {tostring(Started)}`)
        elseif not Started then
            Print(`finalUNC did not teleport: {tostring(Reason)}`)
        end
    end

    if not self.Options.All or not self.View or self.View.IsDead then
        Launch()
        return
    end

    self:Show("Notice", function(View: WindowTypes.View): ()
        View:Notice(
            "Only the teleport checks are left. They rejoin the game and close this window, so copy what you need first. Then run finalUNC again to see their result",
            "Rejoin now",
            Launch
        )
    end)
end

function Session.Rerun(self: Session, Records: { Types.Record }, Choice: Types.Choice): boolean
    if Session.IsRunning() or #Records == 0 then
        return false
    end

    local Jobs: { Types.Job } = {}

    if Choice == "Usual" then
        self.Options = self.Usual
    elseif Choice == "Everything" then
        self.Options = Settings.WithEverything(self.Usual)
    end

    KeepRunning()

    for Position: number, v: Types.Record in Records do
        Runner.Reset(v, self.JobOf[v].Definition)
        Jobs[Position] = self.JobOf[v]
    end

    task.spawn(function(): ()
        self:Run(Jobs)

        if Choice == "Everything" then
            self:Teleport()
        end
    end)

    return true
end

function Session.New(Options: Types.Options, Jobs: { Types.Job }, Definitions: { Types.Definition }): Session
    local Executor: string, ExecutorVersion: string = Env.Executor()
    local Records: { Types.Record }, JobOf: { [Types.Record]: Types.Job } = {}, {}

    for Position: number, v: Types.Job in Jobs do
        Records[Position] = v.Record
        JobOf[v.Record] = v
    end

    return {
        Options = Options,
        Usual = Options,
        Definitions = Definitions,
        JobOf = JobOf,
        Records = Records,
        Done = 0,
        Total = #Jobs,
        Info = {
            Version = Version,
            Executor = Executor,
            ExecutorVersion = ExecutorVersion,
            Roblox = version(),
            Date = ReadDate("%Y-%m-%d %H:%M:%S"),
            Seed = Options.Seed,
        },

        OpenWindow = Session.OpenWindow,
        Show = Session.Show,
        Notice = Session.Notice,
        Started = Session.Started,
        CaseStarted = Session.CaseStarted,
        CaseFinished = Session.CaseFinished,
        Finished = Session.Finished,
        FullText = Session.FullText,
        FixText = Session.FixText,
        Link = Session.Link,
        Publish = Session.Publish,
        Save = Session.Save,
        SaveFixPrompt = Session.SaveFixPrompt,
        Conclude = Session.Conclude,
        Run = Session.Run,
        Rerun = Session.Rerun,
        Teleport = Session.Teleport,
    }
end

return Session
