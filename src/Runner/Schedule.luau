local Checks = require("@finalUNC/Runner/Checks")
local Functions = require("@finalUNC/Runner/Functions")
local Pace = require("@finalUNC/Runner/Pace")
local RunnerTypes = require("@finalUNC/Runner/Types")
local Safe = require("@finalUNC/Shared/Safe")
local Trial = require("@finalUNC/Runner/Trial")
local Types = require("@finalUNC/Types")

export type Queue = {
    Jobs: { Types.Job },
    Next: number,
}

local Schedule = {}

local Workers: number = 8

function Schedule.NewQueue(): Queue
    return {
        Jobs = {},
        Next = 1,
    }
end

function Schedule.Add(Queue: Queue, Job: Types.Job): ()
    Queue.Jobs[#Queue.Jobs + 1] = Job
end

function Schedule.RunInOrder(
    Queue: Queue,
    Options: Types.Options,
    Listener: RunnerTypes.Listener,
    Unfinished: { [Types.Job]: boolean }
): ()
    while Queue.Jobs[Queue.Next] do
        local Job: Types.Job = Queue.Jobs[Queue.Next]

        Queue.Next += 1
        Unfinished[Job] = true

        local Success: boolean, Problem: unknown = Safe.Try(function(): ()
            Functions.Run(Job.Definition, Job.Record, Options, Listener)
        end)

        if Success then
            Unfinished[Job] = nil
        else
            Job.Record.Reason = `finalUNC had an internal error: {Trial.Tidy(Problem)}`
            Checks.Close(Job.Record)
        end

        Pace.Breathe()
    end
end

function Schedule.RunTogether(
    Queues: { Queue },
    Options: Types.Options,
    Listener: RunnerTypes.Listener,
    Unfinished: { [Types.Job]: boolean }
): ()
    local Threads: { thread } = {}

    local function Continue(): boolean
        local IsBusy: boolean = false

        for Index: number, Queue: Queue in Queues do
            local IsDead: boolean = not Threads[Index] or coroutine.status(Threads[Index]) == "dead"

            if IsDead and Queue.Jobs[Queue.Next] then
                Threads[Index] = Safe.Spawn(function(): ()
                    Schedule.RunInOrder(Queue, Options, Listener, Unfinished)
                end)
                IsDead = coroutine.status(Threads[Index]) == "dead"
            end

            IsBusy = IsBusy or not IsDead or Queue.Jobs[Queue.Next] ~= nil
        end

        return IsBusy
    end

    while true do
        local Success: boolean, IsBusy: unknown = coroutine.resume(coroutine.create(Continue))

        if Success and not IsBusy then
            return
        end

        Safe.Rest()
    end
end

local function WaitsForClick(Definition: Types.Definition): boolean
    for _, v: Types.Case in Definition.Cases do
        if v.OptIn == "Prompt" then
            return true
        end
    end

    return Definition.OptIn == "Prompt"
end

local function LaneOf(Definition: Types.Definition, Options: Types.Options): Types.Lane?
    if Options.Debug or Options.Prompt and WaitsForClick(Definition) then
        return "Solo"
    end

    return Definition.Lane
end

function Schedule.Plan(Jobs: { Types.Job }, Options: Types.Options): ({ Queue }, Queue)
    local Free: Queue, Solo: Queue = Schedule.NewQueue(), Schedule.NewQueue()
    local Lanes: { [Types.Lane]: Queue }, Queues: { Queue } = {}, {}

    for _, v: Types.Job in Jobs do
        local Lane: Types.Lane? = LaneOf(v.Definition, Options)

        if Lane == "Solo" then
            Schedule.Add(Solo, v)
        elseif not Lane then
            Schedule.Add(Free, v)
        else
            if not Lanes[Lane] then
                Lanes[Lane] = Schedule.NewQueue()
                Queues[#Queues + 1] = Lanes[Lane]
            end

            Schedule.Add(Lanes[Lane], v)
        end
    end

    for _ = 1, Workers do
        Queues[#Queues + 1] = Free
    end

    return Queues, Solo
end

return Schedule
