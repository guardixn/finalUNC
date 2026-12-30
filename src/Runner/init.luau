local Checks = require("@finalUNC/Runner/Checks")
local Grading = require("@finalUNC/Runner/Grading")
local Pace = require("@finalUNC/Runner/Pace")
local Records = require("@finalUNC/Runner/Records")
local RunnerTypes = require("@finalUNC/Runner/Types")
local Safe = require("@finalUNC/Shared/Safe")
local Schedule = require("@finalUNC/Runner/Schedule")
local Types = require("@finalUNC/Types")

local Runner = {}

local function RunAgain(
    Unfinished: { [Types.Job]: boolean },
    Options: Types.Options,
    Listener: RunnerTypes.Listener
): ()
    for Job: Types.Job in Unfinished do
        local Reason: string = Job.Record.Reason or "finalUNC lost the thread that tested this function"
        local StillUnfinished: { [Types.Job]: boolean }, Queue: Schedule.Queue = {}, Schedule.NewQueue()

        Checks.Close(Job.Record)
        Records.Reset(Job.Record, Job.Definition)
        Schedule.Add(Queue, Job)
        Schedule.RunInOrder(Queue, Options, Listener, StillUnfinished)

        if StillUnfinished[Job] then
            Job.Record.Status, Job.Record.Reason = "Broken", Job.Record.Reason or Reason
            Safe.Try(function(): ()
                Listener.Finished(Job.Record)
            end)
        end
    end
end

function Runner.Run(Jobs: { Types.Job }, Options: Types.Options, Listener: RunnerTypes.Listener): ()
    local Queues: { Schedule.Queue }, Solo: Schedule.Queue = Schedule.Plan(Jobs, Options)
    local Unfinished: { [Types.Job]: boolean } = {}

    Pace.Reset()
    Schedule.RunTogether(Queues, Options, Listener, Unfinished)
    Schedule.RunTogether({ Solo }, Options, Listener, Unfinished)
    RunAgain(Unfinished, Options, Listener)
end

local Silent: RunnerTypes.Listener = {
    Started = function(): () end,
    CaseStarted = function(): () end,
    CaseFinished = function(): () end,
    Finished = function(): () end,
}

local NoSwitches: RunnerTypes.Switches = {
    Lenient = false,
    All = false,
    Debug = false,
    Crash = false,
    Prompt = false,
    Teleport = false,
}

function Runner.Try(Definition: Types.Definition, Target: any): Types.Record
    local Record: Types.Record = Records.New(Definition)

    Checks.Run(Definition, Record, Target, NoSwitches, Silent)
    Grading.Grade(Record)

    return Record
end

function Runner.Refuse(Jobs: { Types.Job }, Reason: string): ()
    for _, v: Types.Job in Jobs do
        Records.SettleAll(v.Record, "Skipped", "Skipped", Reason)
    end
end

return Runner
