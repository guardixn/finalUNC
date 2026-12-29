local Types = require("@finalUNC/Types")

local Env = {}

local Globals: { [string]: any } = getfenv()
local CallLimit: number = 5
local LongestFrame: number = 0.25
local Aliases: { [string]: { string } } = {}
local Functions: { string } = {}
local Stuck: { [unknown]: boolean } = setmetatable({}, {
    __mode = "k",
})

local function Echo(Value: any): any
    return Value
end

local function ReadStack(): string
    return debug.traceback(nil, 4)
end

function Env.Try(Action: () -> ()): (boolean, any, string)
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

    return Success == true and Value == 5 and Env.Try(DoNothing) == true
end

function Env.IsHealthy(): boolean
    local Success: boolean, Result: any = coroutine.resume(coroutine.create(CanCatch))

    return Success and Result
end

function Env.Rest(): ()
    if not Env.IsHealthy() or not pcall(task.wait, 0) then
        game:GetService("RunService").Heartbeat:Wait()
    end
end

function Env.Wait(Seconds: number, IsDone: () -> unknown): boolean
    local Left: number, Last: number = Seconds, os.clock()

    repeat
        if IsDone() then
            return true
        end

        Env.Rest()

        local Now: number = os.clock()

        Left -= math.min(Now - Last, LongestFrame)
        Last = Now
    until Left <= 0

    return not not IsDone()
end

function Env.Spawn(Action: (...any) -> (), ...: any): thread
    local Thread: thread = coroutine.create(Action)
    local CanSpawn: boolean = coroutine.resume(coroutine.create(task.spawn), Thread, ...)

    if not CanSpawn then
        coroutine.resume(Thread, ...)
    end

    return Thread
end

function Env.Within(Seconds: number, Action: any, ...: any): (boolean, any, any)
    if Stuck[Action] then
        return false, "an earlier call of it never returned"
    end

    local IsFinished: boolean, Success: boolean, First: any, Second: any = false, false, nil, nil
    local Thread: thread = Env.Spawn(function(...: any): ()
        if Env.IsHealthy() then
            Success, First, Second = pcall(Action, ...)
        else
            Success, First, Second = true, Action(...)
        end

        IsFinished = true
    end, ...)

    Env.Wait(Seconds, function(): boolean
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

function Env.Call(Action: any, ...: any): (boolean, any, any)
    return Env.Within(CallLimit, Action, ...)
end

function Env.Index(Container: any, Key: any): any
    return Container[Key]
end

function Env.NewIndex(Container: any, Key: any, Value: any): ()
    Container[Key] = Value
end

function Env.Read(Container: any, Key: any): any
    local Success: boolean, Value: any = pcall(Env.Index, Container, Key)

    if not Success then
        return nil
    end

    return Value
end

local function Walk(Root: any, Path: string): any
    local Current: any = Root

    for Part: string in string.gmatch(Path, "[^%.]+") do
        Current = Env.Read(Current, Part)

        if Current == nil then
            return nil
        end
    end

    return Current
end

local HasAsked: boolean, Shared: any = false, nil

local function SharedGlobals(): any
    if HasAsked then
        return Shared
    end

    local Success: boolean, Result: any = Env.Call(Env.Read(Globals, "getgenv"))

    Shared = Success and type(Result) == "table" and Result or nil
    HasAsked = true

    return Shared
end

function Env.Resolve(Path: string): any
    local Found: any = Walk(Globals, Path)

    if Found == nil then
        Found = Walk(SharedGlobals(), Path)
    end

    return Found
end

function Env.Learn(Definitions: { Types.Definition }): ()
    for _, v: Types.Definition in Definitions do
        Aliases[v.Name] = v.Aliases or {}

        if not v.Virtual and not v.IsValue then
            Functions[#Functions + 1] = v.Name
        end
    end
end

function Env.FunctionNames(): { string }
    return Functions
end

function Env.NamesOf(Name: string): { string }
    local Names: { string } = { Name }

    for _, v: string in (Aliases[Name] or {}) do
        Names[#Names + 1] = v
    end

    return Names
end

function Env.FindFirst(Names: { string }): (any, string?)
    for _, v: string in Names do
        local Found: any = Env.Resolve(v)

        if Found ~= nil then
            return Found, v
        end
    end

    return nil, nil
end

function Env.Find(Name: string): (any, string?)
    return Env.FindFirst(Env.NamesOf(Name))
end

function Env.IsCallable(Value: any): boolean
    if type(Value) == "function" then
        return true
    end

    if type(Value) ~= "table" and type(Value) ~= "userdata" then
        return false
    end

    local Success: boolean, Meta: any = pcall(getmetatable, Value)

    if not Success or Meta == nil then
        return false
    end

    return type(Meta) ~= "table" or rawget(Meta, "__call") ~= nil
end

local function Label(Value: unknown): string
    local Success: boolean, Text: unknown = pcall(tostring, Value)

    if not Success or type(Text) ~= "string" then
        return ""
    end

    return string.match(string.sub(string.gsub(Text, "[%c]", " "), 1, 60), "^%s*(.-)%s*$") or ""
end

function Env.Executor(): (string, string)
    local Identify: any = Env.Find("identifyexecutor")
    local Success: boolean, Name: any, Version: any = Env.Call(Identify)

    Name = Success and type(Name) == "string" and Label(Name) or ""

    if Name == "" then
        return "Unknown executor", ""
    end

    return Name, Version ~= nil and Label(Version) or ""
end

return Env
