local Display = require("@finalUNC/Session/Display")
local Ending = require("@finalUNC/Session/Ending")
local Env = require("@finalUNC/Shared/Env")
local Output = require("@finalUNC/Session/Output")
local Progress = require("@finalUNC/Session/Progress")
local Records = require("@finalUNC/Runner/Records")
local Runner = require("@finalUNC/Runner")
local Safe = require("@finalUNC/Shared/Safe")
local Scores = require("@finalUNC/Report/Scores")
local SelfTest = require("@finalUNC/Runner/SelfTest")
local SessionTypes = require("@finalUNC/Session/Types")
local Settings = require("@finalUNC/Settings")
local Teleport = require("@finalUNC/Support/Client/Teleport")
local Types = require("@finalUNC/Types")
local Version = require("@finalUNC/Version")
local WindowTypes = require("@finalUNC/Window/Types")
local Wording = require("@finalUNC/Report/Wording")

local Session = {}

local Print: (...any) -> (), Warn: (...any) -> () = print, warn

function Session.Run(self: SessionTypes.Session, Jobs: { Types.Job }): ()
    local Started: number = os.clock()

    self.Done, self.Total = 0, #Jobs
    self.Problem = SelfTest.FindProblem()

    local HasRun: boolean, RunProblem: unknown = Safe.Try(function(): ()
        if self.Problem then
            self:Notice(Wording.Distrust(self.Problem))
            Runner.Refuse(Jobs, "not run, because the runner failed its own test")
        else
            Runner.Run(Jobs, self.Options, Progress.NewListener(self))
        end
    end)

    if not HasRun then
        Warn(`finalUNC had an internal error: {tostring(RunProblem)}`)
    end

    local Seconds: number = os.clock() - Started
    local Success: boolean, Problem: unknown, Stack: string = Safe.Try(function(): ()
        self:Conclude(Seconds)
    end)

    if not Success then
        Warn(`finalUNC could not finish its report: {tostring(Problem)}\n{Stack}`)
        self:Show("Finish", function(View: WindowTypes.View): ()
            View:Finish(Scores.Summarize(self.Records, Seconds, self.Problem), nil)
        end)
    end

    shared.finalUNCRunning = nil
end

function Session.Teleport(self: SessionTypes.Session): ()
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

function Session.Rerun(self: SessionTypes.Session, Chosen: { Types.Record }, Choice: Types.Choice): boolean
    if Progress.IsRunning() or #Chosen == 0 then
        return false
    end

    local Jobs: { Types.Job } = {}

    if Choice == "Usual" then
        self.Options = self.Usual
    elseif Choice == "Everything" then
        self.Options = Settings.WithEverything(self.Usual)
    end

    Progress.KeepRunning()

    for Position: number, v: Types.Record in Chosen do
        Records.Reset(v, self.JobOf[v].Definition)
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

function Session.New(
    Options: Types.Options,
    Jobs: { Types.Job },
    Definitions: { Types.Definition }
): SessionTypes.Session
    local Executor: string, ExecutorVersion: string = Env.Executor()
    local List: { Types.Record }, JobOf: { [Types.Record]: Types.Job } = {}, {}

    for Position: number, v: Types.Job in Jobs do
        List[Position] = v.Record
        JobOf[v.Record] = v
    end

    return {
        Options = Options,
        Usual = Options,
        Definitions = Definitions,
        JobOf = JobOf,
        Records = List,
        Done = 0,
        Total = #Jobs,
        Info = {
            Version = Version,
            Executor = Executor,
            ExecutorVersion = ExecutorVersion,
            Roblox = version(),
            Date = Output.ReadDate("%Y-%m-%d %H:%M:%S"),
            Seed = Options.Seed,
        },

        OpenWindow = Display.OpenWindow,
        Show = Display.Show,
        Notice = Display.Notice,
        Started = Progress.Started,
        CaseStarted = Progress.CaseStarted,
        CaseFinished = Progress.CaseFinished,
        Finished = Progress.Finished,
        FullText = Output.FullText,
        FixText = Output.FixText,
        Link = Output.Link,
        Publish = Output.Publish,
        Save = Output.Save,
        SaveFixPrompt = Output.SaveFixPrompt,
        Conclude = Ending.Conclude,
        Run = Session.Run,
        Rerun = Session.Rerun,
        Teleport = Session.Teleport,
    }
end

return Session
