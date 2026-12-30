local Check = require("@finalUNC/Core/Check")
local Env = require("@finalUNC/Core/Env")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

export type Listener = {
    Started: (Record: Types.Record) -> (),
    CaseStarted: (Record: Types.Record, Result: Types.CaseResult) -> (),
    CaseFinished: (Record: Types.Record) -> (),
    Finished: (Record: Types.Record) -> (),
}

type Switches = {
    All: boolean,
    Debug: boolean,
    Crash: boolean,
    Prompt: boolean,
    Teleport: boolean,
}

type Details = {
    read What: string?,
    read Expected: string?,
    read Got: string?,
    read Error: string?,
    read Stack: string?,
    read Reason: string?,
    read NeedsLobby: boolean?,
    read NeedsUser: boolean?,
}

type Outcome = {
    HasBegun: boolean,
    IsFinished: boolean,
    WasKilled: boolean,
    IsLate: boolean,
    IsUnclear: boolean,
    Success: boolean,
    Problem: unknown,
    Stack: string,
}

type Queue = {
    Jobs: { Types.Job },
    Next: number,
}

local Runner = {}

local Workers: number = 8
local DefaultTimeout: number = 10
local MostTimeouts: number = 2
local FrameBudget: number = 1 / 90
local LastYield: number = os.clock()
local OpenTests: { [Types.CaseResult]: Types.Test } = {}

local function Breathe(): ()
    if os.clock() - LastYield < FrameBudget then
        return
    end

    Env.Rest()
    LastYield = os.clock()
end

local function Tidy(Problem: unknown): string
    local Text: string = type(Problem) == "string" and Problem or Values.Describe(Problem)

    return (string.gsub(Text, '^%[string ".-"%]:(%d+): ', "line %1: "))
end

local function NewResult(Case: Types.Case): Types.CaseResult
    return {
        Name = Case.Name,
        Level = Case.Level or "Core",
        Expect = Case.Expect,
        Fix = Case.Fix,
        State = "Waiting",
        Notes = {},
        Seconds = 0,
    }
end

local function NewResults(Definition: Types.Definition): { Types.CaseResult }
    local Results: { Types.CaseResult } = {}

    for Position: number, v: Types.Case in Definition.Cases do
        Results[Position] = NewResult(v)
    end

    return Results
end

function Runner.NewRecord(Definition: Types.Definition): Types.Record
    return {
        Name = Definition.Name,
        Category = Definition.Category,
        Tier = Definition.Tier,
        Purpose = Definition.Purpose,
        Signature = Definition.Signature,
        Blind = Definition.Blind,
        Status = "Waiting",
        Cases = NewResults(Definition),
        Passed = 0,
        Failed = 0,
        Skipped = 0,
        Credit = 0,
        Seconds = 0,
    }
end

function Runner.Reset(Record: Types.Record, Definition: Types.Definition): ()
    Record.Purpose, Record.Signature, Record.Blind = Definition.Purpose, Definition.Signature, Definition.Blind
    Record.Status, Record.Cases = "Waiting", NewResults(Definition)
    Record.Passed, Record.Failed, Record.Skipped = 0, 0, 0
    Record.Credit, Record.Seconds = 0, 0
    Record.FoundAs, Record.Reason, Record.NeverReturns, Record.Causes = nil, nil, nil, nil
end

local function Settle(Result: Types.CaseResult, State: Types.State, Details: Details): ()
    Result.State = State
    Result.What, Result.Expected, Result.Got = Details.What, Details.Expected, Details.Got
    Result.Error, Result.Stack = Details.Error, Details.Stack
    Result.Reason = Details.Reason
    Result.NeedsLobby, Result.NeedsUser = Details.NeedsLobby, Details.NeedsUser
end

local function Attempt(Case: Types.Case, Test: Types.Test, Limit: number): Outcome
    local Outcome: Outcome = {
        HasBegun = false,
        IsFinished = false,
        WasKilled = false,
        IsLate = false,
        IsUnclear = false,
        Success = false,
        Problem = nil,
        Stack = "",
    }

    local Thread: thread = Env.Spawn(function(): ()
        Outcome.Success, Outcome.Problem, Outcome.Stack = Env.Try(function(): ()
            Outcome.HasBegun = true
            Case.Run(Test)
        end)
        Outcome.IsFinished = true
    end)

    Env.Wait(Limit, function(): boolean
        return Outcome.IsFinished or coroutine.status(Thread) == "dead"
    end)

    Outcome.WasKilled = not Outcome.IsFinished and coroutine.status(Thread) == "dead"
    Outcome.IsLate = not Outcome.IsFinished and not Outcome.WasKilled
    Outcome.IsUnclear = (Outcome.WasKilled or not Outcome.HasBegun) and not Env.IsHealthy()

    if Outcome.IsLate then
        pcall(task.cancel, Thread)
    end

    return Outcome
end

local function Judge(Test: Types.Test, Outcome: Outcome, Limit: number): (Types.State, Details)
    if Test.Failure then
        return "Failed",
            {
                What = Test.Failure.What,
                Expected = Test.Failure.Expected,
                Got = Test.Failure.Got,
            }
    end

    if Test.SkipReason then
        return "Skipped",
            {
                Reason = Test.SkipReason,
                NeedsLobby = Test.NeedsLobby,
                NeedsUser = Test.NeedsUser,
            }
    end

    if not Outcome.HasBegun then
        return "Failed",
            {
                What = "the check did not start",
                Expected = "pcall, xpcall and task.spawn call each function that they get",
                Got = "a function that never ran",
            }
    end

    if Outcome.IsLate then
        return "Failed",
            {
                What = "the check did not finish",
                Expected = `a result in less than {Limit} seconds`,
                Got = "no result, because a call never returned",
            }
    end

    if Outcome.WasKilled then
        return "Failed",
            {
                What = "the thread of the check was killed",
                Expected = "a normal return or a normal Luau error",
                Got = "a dead thread, with an error that pcall could not catch",
            }
    end

    if not Outcome.Success then
        return "Failed",
            {
                What = "the check stopped with an error",
                Expected = Test.Case.Expect,
                Got = "an unexpected error",
                Error = Tidy(Outcome.Problem),
                Stack = Outcome.Stack,
            }
    end

    if Test.Asserts == 0 then
        return "Skipped", {
            Reason = "this check made no assertion, so it proves nothing",
        }
    end

    return "Passed", {}
end

local function RunCase(
    Definition: Types.Definition,
    Case: Types.Case,
    Result: Types.CaseResult,
    Target: any,
    FoundAs: string?
): boolean
    local Test: Types.Test = Check.New(Definition, Case, Target, FoundAs)
    local Limit: number = Case.Timeout or Definition.Timeout or DefaultTimeout
    local Started: number = os.clock()

    OpenTests[Result] = Test

    local Outcome: Outcome = Attempt(Case, Test, Limit)

    Result.Seconds = os.clock() - Started
    Result.Notes = Test.Notes
    Result.Uses = Test.Uses
    OpenTests[Result] = nil

    for _, v: string in Test:Release() do
        Test:Note(`cleanup had an error: {Tidy(v)}`)
    end

    if Outcome.IsUnclear then
        error("another check changed pcall or xpcall at the same time", 0)
    end

    Settle(Result, Judge(Test, Outcome, Limit))

    return Outcome.IsLate
end

local function IsOn(Options: Switches, Switch: Types.Switch): boolean
    if Switch == "Crash" then
        return Options.Crash
    elseif Switch == "Prompt" then
        return Options.Prompt
    end

    return Options.Teleport
end

local function DescribeSwitch(OptIn: Types.Switch): string
    return `off by default. Set {OptIn} = true in shared.finalUNC, or start "Every single test" in the window`
end

local function OrderOf(Definition: Types.Definition): { number }
    local Order: { number }, Core: { number }, Strict: { number } = {}, {}, {}

    for Position: number, v: Types.Case in Definition.Cases do
        local List: { number } = v.Level == "Strict" and Strict or Core

        if Definition.Ordered or v.OptIn == "Prompt" then
            List = Order
        end

        List[#List + 1] = Position
    end

    for _, List: { number } in { Core, Strict } do
        for _, Position: number in Values.Shuffle(List) do
            Order[#Order + 1] = Position
        end
    end

    return Order
end

local function RunCases(
    Definition: Types.Definition,
    Record: Types.Record,
    Target: any,
    Options: Switches,
    Listener: Listener
): ()
    local Timeouts: number = 0

    for _, Position: number in OrderOf(Definition) do
        local Case: Types.Case, Result: Types.CaseResult = Definition.Cases[Position], Record.Cases[Position]

        if Timeouts >= MostTimeouts and not Options.All then
            Record.NeverReturns = true
            Settle(Result, "Skipped", {
                Reason = `not run, because {MostTimeouts} other checks of this function never finished`,
            })
            continue
        end

        if Case.OptIn and not IsOn(Options, Case.OptIn) then
            Settle(Result, "Skipped", {
                Reason = DescribeSwitch(Case.OptIn),
                NeedsUser = Case.OptIn == "Prompt",
            })
            continue
        end

        Result.State = "Running"
        Listener.CaseStarted(Record, Result)
        Timeouts += RunCase(Definition, Case, Result, Target, Record.FoundAs) and 1 or 0
        Listener.CaseFinished(Record)
        Breathe()
    end
end

local function FirstReason(Record: Types.Record): string
    for _, v: Types.CaseResult in Record.Cases do
        if v.State == "Skipped" and v.Reason then
            return v.Reason
        end
    end

    return "no check could run"
end

local function Grade(Record: Types.Record): ()
    local CoreRan: boolean, CoreFailed: boolean = false, Record.NeverReturns == true

    Record.Passed, Record.Failed, Record.Skipped = 0, 0, 0

    for _, v: Types.CaseResult in Record.Cases do
        if v.State == "Skipped" then
            Record.Skipped += 1
            continue
        end

        local IsCore: boolean = v.Level == "Core"

        CoreRan = CoreRan or IsCore

        if v.State == "Passed" then
            Record.Passed += 1
        else
            Record.Failed += 1
            CoreFailed = CoreFailed or IsCore
        end
    end

    Record.Credit = 0

    if CoreFailed then
        Record.Status = "Broken"
        return
    end

    if not CoreRan then
        Record.Status, Record.Reason = "Skipped", FirstReason(Record)

        if Record.Failed > 0 then
            Record.Status = "Partial"
            Record.Reason = `not in the score, because no core check has a result: {Record.Reason}`
        end

        return
    end

    Record.Status = "Working"
    Record.Credit = Record.Passed / (Record.Passed + Record.Failed)

    if Record.Failed > 0 then
        Record.Status = "Partial"
    end
end

local function SettleAll(
    Record: Types.Record,
    Status: Types.Status,
    State: Types.State,
    Reason: string,
    NeedsUser: boolean?
): ()
    for _, v: Types.CaseResult in Record.Cases do
        Settle(v, State, {
            Reason = Reason,
            NeedsUser = NeedsUser,
        })
    end

    Record.Status = Status
    Record.Reason = Reason
end

local function SettleMissing(Record: Types.Record, IsShown: boolean): ()
    local Status: Types.Status, Reason: string = "Missing", "this executor does not have this function"

    if Record.Tier == "Optional" then
        Reason = "this function is optional and this executor does not have it. That does not change the score"

        if not IsShown then
            Status = "Skipped"
        end
    end

    SettleAll(Record, Status, "NotRun", Reason)
end

local function RunDefinition(
    Definition: Types.Definition,
    Record: Types.Record,
    Options: Types.Options,
    Listener: Listener
): ()
    local Started: number, Target: any, FoundAs: string? = os.clock(), nil, nil

    Record.Status = "Running"
    Listener.Started(Record)

    if not Definition.Virtual then
        Target, FoundAs = Env.Find(Definition.Name)
    end

    if not Definition.Virtual and Target == nil then
        SettleMissing(Record, Options.All)
    elseif Definition.OptIn and not IsOn(Options, Definition.OptIn) then
        SettleAll(Record, "Skipped", "Skipped", DescribeSwitch(Definition.OptIn), Definition.OptIn == "Prompt")
        Record.Skipped = #Record.Cases
    elseif not Definition.Virtual and not Definition.IsValue and not Env.IsCallable(Target) then
        SettleAll(Record, "Broken", "NotRun", `expected a function, got {Values.Describe(Target)}`)
    else
        Record.FoundAs = FoundAs
        RunCases(Definition, Record, Target, Options, Listener)
        Grade(Record)
    end

    Record.Seconds = os.clock() - Started
    Listener.Finished(Record)
end

local function CloseTests(Record: Types.Record): ()
    for _, v: Types.CaseResult in Record.Cases do
        local Test: Types.Test? = OpenTests[v]

        if Test then
            Test:Release()
            OpenTests[v] = nil
        end
    end
end

local function NewQueue(): Queue
    return {
        Jobs = {},
        Next = 1,
    }
end

local function Add(Queue: Queue, Job: Types.Job): ()
    Queue.Jobs[#Queue.Jobs + 1] = Job
end

local function RunInOrder(
    Queue: Queue,
    Options: Types.Options,
    Listener: Listener,
    Unfinished: { [Types.Job]: boolean }
): ()
    while Queue.Jobs[Queue.Next] do
        local Job: Types.Job = Queue.Jobs[Queue.Next]

        Queue.Next += 1
        Unfinished[Job] = true

        local Success: boolean, Problem: unknown = Env.Try(function(): ()
            RunDefinition(Job.Definition, Job.Record, Options, Listener)
        end)

        if Success then
            Unfinished[Job] = nil
        else
            Job.Record.Reason = `finalUNC had an internal error: {Tidy(Problem)}`
            CloseTests(Job.Record)
        end

        Breathe()
    end
end

local function RunTogether(
    Queues: { Queue },
    Options: Types.Options,
    Listener: Listener,
    Unfinished: { [Types.Job]: boolean }
): ()
    local Threads: { thread } = {}

    local function Continue(): boolean
        local IsBusy: boolean = false

        for Index: number, Queue: Queue in Queues do
            local IsDead: boolean = not Threads[Index] or coroutine.status(Threads[Index]) == "dead"

            if IsDead and Queue.Jobs[Queue.Next] then
                Threads[Index] = Env.Spawn(function(): ()
                    RunInOrder(Queue, Options, Listener, Unfinished)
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

        Env.Rest()
    end
end

local function RunAgain(Unfinished: { [Types.Job]: boolean }, Options: Types.Options, Listener: Listener): ()
    for Job: Types.Job in Unfinished do
        local Reason: string = Job.Record.Reason or "finalUNC lost the thread that tested this function"
        local StillUnfinished: { [Types.Job]: boolean }, Queue: Queue = {}, NewQueue()

        CloseTests(Job.Record)
        Runner.Reset(Job.Record, Job.Definition)
        Add(Queue, Job)
        RunInOrder(Queue, Options, Listener, StillUnfinished)

        if StillUnfinished[Job] then
            Job.Record.Status, Job.Record.Reason = "Broken", Job.Record.Reason or Reason
            Env.Try(function(): ()
                Listener.Finished(Job.Record)
            end)
        end
    end
end

local function NeedsUser(Definition: Types.Definition): boolean
    for _, v: Types.Case in Definition.Cases do
        if v.OptIn == "Prompt" then
            return true
        end
    end

    return Definition.OptIn == "Prompt"
end

local function LaneOf(Definition: Types.Definition, Options: Types.Options): Types.Lane?
    if Options.Debug or Options.Prompt and NeedsUser(Definition) then
        return "Solo"
    end

    return Definition.Lane
end

local function Plan(Jobs: { Types.Job }, Options: Types.Options): ({ Queue }, Queue)
    local Free: Queue, Solo: Queue = NewQueue(), NewQueue()
    local Lanes: { [Types.Lane]: Queue }, Queues: { Queue } = {}, {}

    for _, v: Types.Job in Jobs do
        local Lane: Types.Lane? = LaneOf(v.Definition, Options)

        if Lane == "Solo" then
            Add(Solo, v)
        elseif not Lane then
            Add(Free, v)
        else
            if not Lanes[Lane] then
                Lanes[Lane] = NewQueue()
                Queues[#Queues + 1] = Lanes[Lane]
            end

            Add(Lanes[Lane], v)
        end
    end

    for _ = 1, Workers do
        Queues[#Queues + 1] = Free
    end

    return Queues, Solo
end

function Runner.Run(Jobs: { Types.Job }, Options: Types.Options, Listener: Listener): ()
    local Queues: { Queue }, Solo: Queue = Plan(Jobs, Options)
    local Unfinished: { [Types.Job]: boolean } = {}

    LastYield = os.clock()
    RunTogether(Queues, Options, Listener, Unfinished)
    RunTogether({ Solo }, Options, Listener, Unfinished)
    RunAgain(Unfinished, Options, Listener)
end

local Silent: Listener = {
    Started = function(): () end,
    CaseStarted = function(): () end,
    CaseFinished = function(): () end,
    Finished = function(): () end,
}

local NoSwitches: Switches = {
    All = false,
    Debug = false,
    Crash = false,
    Prompt = false,
    Teleport = false,
}

function Runner.Try(Definition: Types.Definition, Target: any): Types.Record
    local Record: Types.Record = Runner.NewRecord(Definition)

    RunCases(Definition, Record, Target, NoSwitches, Silent)
    Grade(Record)

    return Record
end

function Runner.Refuse(Jobs: { Types.Job }, Reason: string): ()
    for _, v: Types.Job in Jobs do
        SettleAll(v.Record, "Skipped", "Skipped", Reason)
    end
end

return Runner
