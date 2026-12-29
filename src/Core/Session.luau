local Env: {[string]: any} = Import("Core/Env")
local Flight: {[string]: any} = Import("Core/Flight")
local Report: {[string]: any} = Import("Core/Report")
local Runner: {[string]: any} = Import("Core/Runner")
local SelfTest: {[string]: any} = Import("Core/SelfTest")
local TestFiles: {[string]: any} = Import("Core/TestFiles")
local Window: {[string]: any} = Import("Core/Window")

local Session: {[string]: any} = {}

local Print: (...any) -> (), Warn: (...any) -> () = print, warn
local StaleAfter: number = 180
local FilesShown: number = 5

function Session.IsRunning(): boolean
    local Last: any = shared.finalUNCRunning

    return type(Last) == "number" and os.clock() - Last < StaleAfter
end

local function KeepRunning(): ()
    shared.finalUNCRunning = os.clock()
end

local function ReadDate(Format: string): string
    local Success: boolean, Text: any = pcall(function()
        return os.date(Format)
    end)

    return Success and type(Text) == "string" and Text or tostring(os.time())
end

function Session.New(Options: any, Jobs: {any}): any
    local Executor: string, ExecutorVersion: string = Env.Executor()
    local self: any = Env.NewObject(Session, {
        Options = Options,
        JobOf = {},
        Records = {},
        Done = 0,
        Total = #Jobs,
        Info = {
            Version = Version,
            Executor = Executor,
            ExecutorVersion = ExecutorVersion,
            Roblox = version(),
            Date = ReadDate("%Y-%m-%d %H:%M:%S"),
            Seed = Options.Seed
        }
    })

    for Position: number, v: any in Jobs do
        self.Records[Position] = v.Record
        self.JobOf[v.Record] = v
    end

    return self
end

local function CopyText(Text: string): boolean
    local Copy: any = (Env.Find("setclipboard")) or Env.Resolve("setrbxclipboard")

    return type(Copy) == "function" and (Env.Call(Copy, Text))
end

function Session:OpenWindow(): ()
    local Success: boolean, Problem: any = Env.Try(function(): ()
        self.View = Window.New({
            Info = self.Info,
            Records = self.Records,
            Copy = CopyText,
            FullText = function(): string
                return self:FullText()
            end,
            RecordText = function(Record: any): string
                return table.concat(Report.RecordLines(Record), "\n")
            end,
            Rerun = function(Records: {any}): boolean
                return self:Rerun(Records)
            end
        })
    end)

    if not Success then
        Warn(`finalUNC could not make its window: {tostring(Problem)}`)
    end
end

function Session:Show(Method: string, First: any, Second: any): ()
    if not self.View then
        return
    end

    local Success: boolean, Problem: any = Env.Try(function(): ()
        self.View[Method](self.View, First, Second)
    end)

    if not Success and Env.IsHealthy() then
        Warn(`finalUNC closed its window, because {Method} had an error: {tostring(Problem)}`)
        pcall(self.View.Destroy, self.View)
        self.View = nil
    end
end

function Session:Notice(Text: string): ()
    Warn(`finalUNC: {Text}`)
    self:Show("Notice", Text)
end

function Session:Started(Record: any): ()
    KeepRunning()
    Flight.Mark(Record.Name, "")
    self:Show("Update", Record)
    self:Show("Progress", self.Done, self.Total)
end

function Session:CaseStarted(Record: any, Case: any): ()
    self:Show("Testing", Record, Case)

    if self.Options.Debug or self.Options.Crash then
        Flight.Mark(Record.Name, Case.Name)
    end
end

function Session:CaseFinished(Record: any): ()
    KeepRunning()
    self:Show("Update", Record)
end

function Session:Finished(Record: any): ()
    self.Done += 1
    Flight.Clear(Record.Name)
    self:Show("Update", Record)
    self:Show("Progress", self.Done, self.Total)
end

function Session:FullText(): string
    return Report.FullText(self.Records, self.Summary or Report.Summarize(self.Records, 0), self.Info)
end

function Session:Publish(): ()
    local Functions: {[string]: any} = {}

    for _, v: any in self.Records do
        Functions[v.Name] = v
    end

    shared.finalUNCResults = {
        Version = self.Info.Version,
        Executor = self.Info.Executor,
        ExecutorVersion = self.Info.ExecutorVersion,
        Date = self.Info.Date,
        Summary = self.Summary,
        Functions = Functions
    }
end

local function IsSaved(Path: string, Text: string): boolean
    local CanRead: boolean, Saved: any = Env.Call(Env.Resolve("readfile"), Path)

    if CanRead and type(Saved) == "string" then
        return #Saved >= #Text
    end

    local CanAsk: boolean, Found: any = Env.Call(Env.Resolve("isfile"), Path)

    return CanAsk and Found == true
end

function Session:Save(): string?
    local Path: string, Text: string = `finalUNC/finalUNC-results-{ReadDate("%Y-%m-%d-%H%M%S")}.txt`, self:FullText()

    if not Flight.PrepareFolder() or not Env.Call(Env.Resolve("writefile"), Path, Text) then
        return nil
    end

    return IsSaved(Path, Text) and Path or nil
end

local function PrintLeftFiles(Files: {string}): ()
    if #Files == 0 then
        return
    end

    local Names: string = table.concat(Files, ", ", 1, math.min(#Files, FilesShown))
    local More: string = #Files > FilesShown and ` and {#Files - FilesShown} more that start with finalUNC-` or ""

    Print(`These test files stay in the workspace, because finalUNC could not prove that this executor deletes only the path that it gets: {Names}{More}`)
end

function Session:Conclude(Seconds: number): ()
    Flight.Stop()

    local LeftFiles: {string}, Saved: string? = TestFiles.ClearAll(), nil

    self.Summary = Report.Summarize(self.Records, Seconds, self.Problem)
    self:Publish()

    if self.Options.Save then
        Saved = self:Save()
    end

    Print(table.concat(Report.ConsoleLines(self.Records, self.Summary, self.Info), "\n"))

    if Saved then
        Print(`The full report with details is in workspace/{Saved}`)
    elseif self.Options.Save then
        Print("The full report is not saved, because this executor cannot write a file that it can read again. Use Copy report in the window, or read shared.finalUNCResults")
    end

    PrintLeftFiles(LeftFiles)
    self:Show("Finish", self.Summary, Saved)
end

function Session:Run(Jobs: {any}): ()
    local Started: number = os.clock()

    self.Done, self.Total = 0, #Jobs
    self.Problem = SelfTest.FindProblem()

    local HasRun: boolean, RunProblem: any = Env.Try(function(): ()
        if self.Problem then
            self:Notice(Report.Distrust(self.Problem))
            Runner.Refuse(Jobs, "not run, because the runner failed its own test")
        else
            Runner.Run(Jobs, self.Options, self)
        end
    end)

    if not HasRun then
        Warn(`finalUNC had an internal error: {tostring(RunProblem)}`)
    end

    local Seconds: number = os.clock() - Started
    local Success: boolean, Problem: any, Stack: string = Env.Try(function(): ()
        self:Conclude(Seconds)
    end)

    if not Success then
        Warn(`finalUNC could not finish its report: {tostring(Problem)}\n{Stack}`)
        self:Show("Finish", Report.Summarize(self.Records, Seconds, self.Problem), nil)
    end

    shared.finalUNCRunning = nil
end

function Session:Rerun(Records: {any}): boolean
    if Session.IsRunning() or #Records == 0 then
        return false
    end

    local Jobs: {any} = {}

    KeepRunning()

    for Position: number, v: any in Records do
        Runner.Reset(v, self.JobOf[v].Definition)
        Jobs[Position] = self.JobOf[v]
    end

    task.spawn(function(): ()
        self:Run(Jobs)
    end)

    return true
end

return Session