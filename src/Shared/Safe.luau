local Safe = {}

local CallLimit: number = 5
local LongestFrame: number = 0.25
local Stuck: { [unknown]: boolean } = setmetatable({}, {
    __mode = "k",
})

local function Echo(Value: any): any
    return Value
end

local function ReadStack(): string
    return debug.traceback(nil, 4)
end

function Safe.Try(Action: () -> ()): (boolean, any, string)
    local HasEnded: boolean, Stack: string = false, ""
    local _, Problem: any = (xpcall or pcall)(function(): any
        Action()
        HasEnded = true

        return nil
    end, function(Problem: any): any
        local HasStack: boolean, Text: unknown = pcall(ReadStack)

        Stack = HasStack and type(Text) == "string" and Text or ""

        return Problem
    end)

    return HasEnded, Problem, Stack
end

local function DoNothing(): () end

local function CanCatch(): boolean
    local Success: boolean, Value: unknown = pcall(Echo, 5)

    return Success == true and Value == 5 and Safe.Try(DoNothing) == true
end

function Safe.IsHealthy(): boolean
    local Success: boolean, Result: any = coroutine.resume(coroutine.create(CanCatch))

    return Success and Result
end

function Safe.Rest(): ()
    if not Safe.IsHealthy() or not pcall(task.wait, 0) then
        game:GetService("RunService").Heartbeat:Wait()
    end
end

function Safe.Wait(Seconds: number, IsDone: () -> unknown): boolean
    local Left: number, Last: number = Seconds, os.clock()

    repeat
        if IsDone() then
            return true
        end

        Safe.Rest()

        local Now: number = os.clock()

        Left -= math.min(Now - Last, LongestFrame)
        Last = Now
    until Left <= 0

    return not not IsDone()
end

function Safe.Spawn(Action: (...any) -> (), ...: any): thread
    local Thread: thread = coroutine.create(Action)
    local CanSpawn: boolean = coroutine.resume(coroutine.create(task.spawn), Thread, ...)

    if not CanSpawn then
        coroutine.resume(Thread, ...)
    end

    return Thread
end

function Safe.Within(Seconds: number, Action: any, ...: any): (boolean, any, any)
    if Stuck[Action] then
        return false, "an earlier call of it never returned"
    end

    local IsFinished: boolean, Success: boolean, First: any, Second: any = false, false, nil, nil
    local Thread: thread = Safe.Spawn(function(...: any): ()
        if Safe.IsHealthy() then
            Success, First, Second = pcall(Action, ...)
        else
            Success, First, Second = true, Action(...)
        end

        IsFinished = true
    end, ...)

    Safe.Wait(Seconds, function(): boolean
        return IsFinished or coroutine.status(Thread) == "dead"
    end)

    if IsFinished then
        return Success, First, Second
    end

    if coroutine.status(Thread) == "dead" then
        return false, "its thread was killed"
    end

    Stuck[Action] = true
    pcall(task.cancel, Thread)

    return false, `it did not return in {Seconds} seconds`
end

function Safe.Call(Action: any, ...: any): (boolean, any, any)
    return Safe.Within(CallLimit, Action, ...)
end

return Safe
