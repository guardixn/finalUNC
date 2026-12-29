local Env: {[string]: any} = Import("Core/Env")
local Check: {[string]: any} = Import("Core/Check")
local Values: {[string]: any} = Import("Core/Values")

local Runner: {[string]: any} = {}

local Workers: number = 8
local DefaultTimeout: number = 10
local MostTimeouts: number = 2
local FrameBudget: number = 1 / 90
local LastYield: number = os.clock()
local OpenTests: {[any]: any} = {}

local function Breathe(): ()
    if os.clock() - LastYield < FrameBudget then
        return
    end

    Env.Rest()
    LastYield = os.clock()
end

local function Tidy(Problem: any): string
    local Text: string = type(Problem) == "string" and Problem or Check.Describe(Problem)

    return (string.gsub(Text, "^%[string \".-\"%]:(%d+): ", "line %1: "))
end

local function NewResult(Case: any): any
    return {
        Name = Case.Name,
        Level = Case.Level or "Core",
        Expect = Case.Expect,
        Fix = Case.Fix,
        State = "Waiting",
        Notes = {},
        Seconds = 0
    }
end

function Runner.NewRecord(Definition: any): any
    local Cases: {any} = {}

    for Position: number, v: any in Definition.Cases do
        Cases[Position] = NewResult(v)
    end

    return {
        Name = Definition.Name,
        Category = Definition.Category,
        Tier = Definition.Tier or "Standard",
        Purpose = Definition.Purpose,
        Signature = Definition.Signature,
        Blind = Definition.Blind,
        Status = "Waiting",
        Cases = Cases,
        Passed = 0,
        Failed = 0,
        Skipped = 0,
        Credit = 0,
        Seconds = 0
    }
end

function Runner.Reset(Record: any, Definition: any): ()
    for Key: string in Record do
        Record[Key] = nil
    end

    for Key: string, Value: any in Runner.NewRecord(Definition) do
        Record[Key] = Value
    end
end

local function Settle(Result: any, State: string, Fields: {[string]: any}?): ()
    Result.State = State

    for Key: string, Value: any in (Fields or {}) do
        Result[Key] = Value
    end
end

local function Attempt(Case: any, Test: any, Limit: number): any
    local Outcome: {[string]: any} = {}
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

local function Judge(Test: any, Outcome: any, Limit: number): (string, {[string]: any}?)
    if Test.Failure then
        return "Failed", Test.Failure
    end

    if Test.SkipReason then
        return "Skipped", {
            Reason = Test.SkipReason,
            NeedsLobby = Test.NeedsLobby
        }
    end

    if not Outcome.HasBegun then
        return "Failed", {
            What = "the check did not start",
            Expected = "pcall, xpcall and task.spawn call each function that they get",
            Got = "a function that never ran"
        }
    end

    if Outcome.IsLate then
        return "Failed", {
            What = "the check did not finish",
            Expected = `a result in less than {Limit} seconds`,
            Got = "no result, because a call never returned"
        }
    end

    if Outcome.WasKilled then
        return "Failed", {
            What = "the thread of the check was killed",
            Expected = "a normal return or a normal Luau error",
            Got = "a dead thread, with an error that pcall could not catch"
        }
    end

    if not Outcome.Success then
        return "Failed", {
            What = "the check stopped with an error",
            Expected = Test.Case.Expect,
            Got = "an unexpected error",
            Error = Tidy(Outcome.Problem),
            Stack = Outcome.Stack
        }
    end

    if Test.Asserts == 0 then
        return "Skipped", {
            Reason = "this check made no assertion, so it proves nothing"
        }
    end

    return "Passed", nil
end

local function RunCase(Definition: any, Case: any, Result: any, Target: any, FoundAs: string?): boolean
    local Test: any = Check.New(Definition, Case, Target, FoundAs)
    local Limit: number = Case.Timeout or Definition.Timeout or DefaultTimeout
    local Started: number = os.clock()

    OpenTests[Result] = Test

    local Outcome: any = Attempt(Case, Test, Limit)

    Result.Seconds = os.clock() - Started
    Result.Notes = Test.Notes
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

local function DescribeSwitch(OptIn: string): string
    return `off by default, set {OptIn} = true in shared.finalUNC to run it`
end

local function OrderOf(Definition: any): {number}
    local Order: {number}, Core: {number}, Strict: {number} = {}, {}, {}

    for Position: number, v: any in Definition.Cases do
        local List: {number} = v.Level == "Strict" and Strict or Core

        if Definition.Ordered or v.OptIn == "Prompt" then
            List = Order
        end

        List[#List + 1] = Position
    end

    for _, List: {number} in {Core, Strict} do
        for _, Position: number in Values.Shuffle(List) do
            Order[#Order + 1] = Position
        end
    end

    return Order
end

local function RunCases(Definition: any, Record: any, Target: any, Options: any, Listener: any): ()
    local Timeouts: number = 0

    for _, Position: number in OrderOf(Definition) do
        local Case: any, Result: any = Definition.Cases[Position], Record.Cases[Position]

        if Timeouts >= MostTimeouts then
            Record.NeverReturns = true
            Settle(Result, "Skipped", {
                Reason = `not run, because {MostTimeouts} other checks of this function never finished`
            })
            continue
        end

        if Case.OptIn and not Options[Case.OptIn] then
            Settle(Result, "Skipped", {
                Reason = DescribeSwitch(Case.OptIn)
            })
            continue
        end

        Result.State = "Running"
        Listener:CaseStarted(Record, Result)
        Timeouts += RunCase(Definition, Case, Result, Target, Record.FoundAs) and 1 or 0
        Listener:CaseFinished(Record)
        Breathe()
    end
end

local function FirstReason(Record: any): string
    for _, v: any in Record.Cases do
        if v.State == "Skipped" then
            return v.Reason
        end
    end

    return "no check could run"
end

local function Grade(Record: any): ()
    local CoreRan: boolean, CoreFailed: boolean = false, Record.NeverReturns == true

    Record.Passed, Record.Failed, Record.Skipped = 0, 0, 0

    for _, v: any in Record.Cases do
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
        Record.Status = Record.Failed == 0 and "Skipped" or "Partial"
        Record.Reason = FirstReason(Record)
        return
    end

    Record.Status = Record.Failed == 0 and "Working" or "Partial"
    Record.Credit = Record.Passed / (Record.Passed + Record.Failed)
end

local function SettleAll(Record: any, Status: string, State: string, Reason: string): ()
    for _, v: any in Record.Cases do
        Settle(v, State, {
            Reason = Reason
        })
    end

    Record.Status = Status
    Record.Reason = Reason
end

local function RunDefinition(Definition: any, Record: any, Options: any, Listener: any): ()
    local Started: number, Target: any, FoundAs: string? = os.clock(), nil, nil

    Record.Status = "Running"
    Listener:Started(Record)

    if not Definition.Virtual then
        Target, FoundAs = Env.Find(Definition.Name)
    end

    if not Definition.Virtual and Target == nil then
        SettleAll(Record, "Missing", "NotRun", "this executor does not have this function")
    elseif Definition.OptIn and not Options[Definition.OptIn] then
        SettleAll(Record, "Skipped", "Skipped", DescribeSwitch(Definition.OptIn))
        Record.Skipped = #Record.Cases
    elseif not Definition.Virtual and not Definition.IsValue and not Env.IsCallable(Target) then
        SettleAll(Record, "Broken", "NotRun", `expected a function, got {Check.Describe(Target)}`)
    else
        Record.FoundAs = FoundAs
        RunCases(Definition, Record, Target, Options, Listener)
        Grade(Record)
    end

    Record.Seconds = os.clock() - Started
    Listener:Finished(Record)
end

local function CloseTests(Record: any): ()
    for _, v: any in Record.Cases do
        if OpenTests[v] then
            OpenTests[v]:Release()
            OpenTests[v] = nil
        end
    end
end

local function NewQueue(): any
    return {
        Jobs = {},
        Next = 1
    }
end

local function Add(Queue: any, Job: any): ()
    Queue.Jobs[#Queue.Jobs + 1] = Job
end

local function RunInOrder(Queue: any, Options: any, Listener: any, Unfinished: {[any]: boolean}): ()
    while Queue.Jobs[Queue.Next] do
        local Job: any = Queue.Jobs[Queue.Next]

        Queue.Next += 1
        Unfinished[Job] = true

        local Success: boolean, Problem: any = Env.Try(function(): ()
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

local function RunTogether(Queues: {any}, Options: any, Listener: any, Unfinished: {[any]: boolean}): ()
    local Threads: {thread} = {}

    local function Continue(): boolean
        local IsBusy: boolean = false

        for Index: number, Queue: any in Queues do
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
        local Success: boolean, IsBusy: any = coroutine.resume(coroutine.create(Continue))

        if Success and not IsBusy then
            return
        end

        Env.Rest()
    end
end

local function RunAgain(Unfinished: {[any]: boolean}, Options: any, Listener: any): ()
    for Job: any in Unfinished do
        local Reason: string = Job.Record.Reason or "finalUNC lost the thread that tested this function"
        local StillUnfinished: {[any]: boolean}, Queue: any = {}, NewQueue()

        CloseTests(Job.Record)
        Runner.Reset(Job.Record, Job.Definition)
        Add(Queue, Job)
        RunInOrder(Queue, Options, Listener, StillUnfinished)

        if StillUnfinished[Job] then
            Job.Record.Status, Job.Record.Reason = "Broken", Job.Record.Reason or Reason
            Env.Try(function(): ()
                Listener:Finished(Job.Record)
            end)
        end
    end
end

local function NeedsUser(Definition: any): boolean
    for _, v: any in Definition.Cases do
        if v.OptIn == "Prompt" then
            return true
        end
    end

    return Definition.OptIn == "Prompt"
end

local function LaneOf(Definition: any, Options: any): string?
    if Options.Debug or Options.Prompt and NeedsUser(Definition) then
        return "Solo"
    end

    return Definition.Lane
end

local function Plan(Jobs: {any}, Options: any): ({any}, any)
    local Free: any, Solo: any = NewQueue(), NewQueue()
    local Lanes: {[string]: any}, Queues: {any} = {}, {}

    for _, v: any in Jobs do
        local Lane: string? = LaneOf(v.Definition, Options)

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

function Runner.Run(Jobs: {any}, Options: any, Listener: any): ()
    local Queues: {any}, Solo: any = Plan(Jobs, Options)
    local Unfinished: {[any]: boolean} = {}

    LastYield = os.clock()
    RunTogether(Queues, Options, Listener, Unfinished)
    RunTogether({Solo}, Options, Listener, Unfinished)
    RunAgain(Unfinished, Options, Listener)
end

local Silent: {[string]: any} = {
    CaseStarted = function(): () end,
    CaseFinished = function(): () end
}

function Runner.Try(Definition: any, Target: any): any
    local Record: any = Runner.NewRecord(Definition)

    RunCases(Definition, Record, Target, {}, Silent)
    Grade(Record)

    return Record
end

function Runner.Refuse(Jobs: {any}, Reason: string): ()
    for _, v: any in Jobs do
        SettleAll(v.Record, "Skipped", "Skipped", Reason)
    end
end

return Runner