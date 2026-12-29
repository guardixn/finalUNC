local Env = require("@finalUNC/Core/Env")
local Judge = require("@finalUNC/Support/Judge")
local Lobby = require("@finalUNC/Support/Lobby")
local Proof = require("@finalUNC/Support/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Actors = {}

local Template: string = [[
local Report = game:GetService("Workspace"):FindFirstChild("$NAME")
if not Report then
    return
end
pcall(task.synchronize)
if Report:GetAttribute("Started") then
    return
end
Report:SetAttribute("Started", true)
Report:SetAttribute("Count", (select("#", ...)))
local Begin = os.clock()
local function Find(...)
    for _, Path in {...} do
        local Value = getfenv()
        for Part in string.gmatch(Path, "[^%.]+") do
            Value = type(Value) == "table" and Value[Part] or nil
        end
        if Value ~= nil then
            return Value
        end
    end
    error("the code in the Actor cannot find the function " .. (...), 0)
end
local function CanEnterParallel()
    local Moved = pcall(task.desynchronize)
    pcall(task.synchronize)
    return Moved
end
local function IsInParallelPhase()
    local HasWritten = pcall(function()
        Report.Name = Report.Name
    end)
    local _, Text = pcall(function()
        for _ = Report, 1 do
        end
    end)
    return not HasWritten and string.find(tostring(Text), "got Instance", 1, true) ~= nil
end
local function EnterParallel()
    if not pcall(task.desynchronize) or not IsInParallelPhase() then
        Report:SetAttribute("NoActor", true)
        error("the thread has no Actor", 0)
    end
end
local Success, Problem = pcall(function(...)
    $SETUP
    $BODY
end, ...)
pcall(task.synchronize)
if not Success then
    Report:SetAttribute("Problem", tostring(Problem))
end
Report:SetAttribute("Done", true)
while Report:GetAttribute("Hold") and os.clock() - Begin < 30 do
    task.wait()
end
]]

local OpenChannel: string = [[local Channel = Target(Report:GetAttribute("Channel"))
    if Channel == nil then
        error("getcommchannel returned nil for the id of a real channel", 0)
    end]]

local ProofPlan: any = {
    Body = [[local HasMoved, Reason = pcall(task.desynchronize)
    local IsParallel = HasMoved and IsInParallelPhase()
    pcall(task.synchronize)
    Report:SetAttribute("HasMoved", HasMoved)
    Report:SetAttribute("Reason", tostring(Reason))
    Report:SetAttribute("IsParallel", IsParallel)
    local function Read(Table)
        return type(Table) == "table" and rawget(Table, "TestbedSecret") or nil
    end
    local Secret = Read(shared)
    if not Secret and getrenv then
        Secret = Read(getrenv().shared)
    end
    if not Secret and getgc then
        for _, v in getgc(true) do
            Secret = Secret or Read(v)
        end
    end
    Report:SetAttribute("Secret", Secret)
    Report:SetAttribute("CanSearch", getrenv ~= nil or getgc ~= nil)]],
}

local Seconds: { [string]: number } = {
    Lobby = 2,
    New = 3,
    Script = 4,
    Game = 2,
}

local InactiveWords: { string } = { "active", "no state", "not ready", "not running", "initialized" }
local WorkingSource: string? = nil
local ScriptFailed: boolean = false
local LastFailure: any = nil

local function FindInActor(Name: string): string
    return `local Target = Find("{table.concat(Env.NamesOf(Name), '", "')}")`
end

local function SetupOf(Plan: any): string
    local Setup: string = ""

    if Plan.Channel ~= nil then
        Setup = `{FindInActor("getcommchannel")}\n    {OpenChannel}`
    elseif Plan.Uses then
        Setup = FindInActor(Plan.Uses)
    end

    if Plan.NeedsActor then
        Setup = `EnterParallel()\n    task.synchronize()\n    {Setup}`
    end

    return Setup
end

function Actors.Prepare(Test: Types.Test, Plan: any): (any, string)
    local Report = Test:Make("Folder", {
        Name = Values.RandomName(16),
        Parent = workspace,
    })
    local Pointer = Instance.new("ObjectValue")

    Pointer.Name = "Actor"
    Pointer.Parent = Report
    Report:SetAttribute("Channel", Plan.Channel)

    for Key: string, Value: any in (Plan.Values or {}) do
        Report:SetAttribute(Key, Value)
    end

    if Plan.Hold then
        Report:SetAttribute("Hold", true)
        Test:Defer(function()
            Report:SetAttribute("Hold", nil)
        end)
    end

    local Source: string = string.gsub(Template, "%$(%u+)", {
        NAME = Report.Name,
        SETUP = SetupOf(Plan),
        BODY = Plan.Body or "",
    })

    return Report, Source
end

function Actors.InLobby(Name: string): any
    return Lobby.Find("Scripts", `Actors.{Name}`)
end

local function NewActor(Test: Types.Test): any
    return Test:Make("Actor", {
        Name = Values.RandomName(16),
    })
end

local Sources: { [string]: (any) -> any } = {
    Lobby = function(): any
        return Actors.InLobby("Messages")
    end,
    New = function(Test: Types.Test): any
        local Actor = NewActor(Test)

        Actor.Parent = workspace

        return Actor
    end,
    Script = function(Test: Types.Test): any
        local Player = game:GetService("Players").LocalPlayer
        local Scripts: any = Player and Player:FindFirstChildOfClass("PlayerScripts")
        local Container: any = Scripts or Player and Player:FindFirstChildOfClass("PlayerGui")

        if not Container then
            return nil
        end

        local Actor = NewActor(Test)

        Instance.new("LocalScript").Parent = Actor
        Actor.Parent = Container
        task.wait()
        task.wait()

        return Actor
    end,
    Game = function(): any
        local Success: boolean, List: any = pcall((Env.Find("getactors")))

        for _, v: any in (Success and type(List) == "table" and List or {}) do
            local IsActor: boolean = typeof(v) == "Instance" and v:IsA("Actor") and v:IsDescendantOf(game)

            if IsActor and v:FindFirstChildWhichIsA("LuaSourceContainer", true) then
                return v
            end
        end

        return nil
    end,
}

local function TrySource(Test: Types.Test, Name: string, Plan: any, ...: any): (any, string?)
    local Actor: any = Sources[Name](Test)

    if not Actor then
        return nil, nil
    end

    local Run = Test:Need("runonactor")
    local Report, Source: string = Actors.Prepare(Test, Plan)
    local Deadline: number = os.clock() + Seconds[Name] + (WorkingSource and 3 or 0)
    local Problem: string? = nil

    Report.Actor.Value = Actor

    repeat
        local Success: boolean, Result: any = pcall(Run, Actor, Source, ...)
        local Patience: number = Name == "Script" and 0.5 or Seconds[Name]

        Problem = not Success and tostring(Result) or nil

        if
            Test:Until(function()
                return Report:GetAttribute("Started")
            end, Success and Patience or 0.25)
        then
            return {
                Actor = Actor,
                Report = Report,
                Source = Name,
            }
        end
    until os.clock() >= Deadline or not Success and Name ~= "Script"

    if Name == "New" or Name == "Script" then
        Actor:Destroy()
    end

    return nil, Problem
end

local function Order(Plan: any): { string }
    if Plan.Script and not ScriptFailed and WorkingSource ~= "Game" then
        return { "Script", "New", "Lobby", "Game" }
    end

    return WorkingSource and { WorkingSource } or { "Lobby", "New", "Script", "Game" }
end

local function HasFailedBefore(Test: Types.Test): boolean
    if not LastFailure or LastFailure.Users[Test.Case] and LastFailure.Users[Test.Case] ~= Test then
        return false
    end

    return LastFailure.Owner == "runonactor" or Test.Definition.Name ~= "runonactor"
end

local function Attempt(Test: Types.Test, Plan: any, ...: any): (any, string)
    Test:Need("runonactor")

    if HasFailedBefore(Test) then
        LastFailure.Users[Test.Case] = Test

        return nil, LastFailure.Reason
    end

    local Reason: string = "the source never started"

    if WorkingSource == "Game" then
        Reason = "no active Actor is left in the game"
    end

    for _, Name: string in Order(Plan) do
        local Session, Problem: string? = TrySource(Test, Name, Plan, ...)

        if Session then
            LastFailure = nil

            if not Plan.Script or Name == "Game" then
                WorkingSource = Name
            end

            return Session, ""
        end

        ScriptFailed = ScriptFailed or Plan.Script and Name == "Script"
        Reason = Problem and `the source never started, and the call raised the error "{Problem}"` or Reason
    end

    if not WorkingSource then
        LastFailure = {
            Reason = Reason,
            Owner = Test.Definition.Name,
            Users = {
                [Test.Case] = Test,
            },
        }
    end

    return nil, Reason
end

local function IsInactive(Reason: string): boolean
    if WorkingSource and WorkingSource ~= "Game" then
        return false
    end

    for _, v: string in InactiveWords do
        if string.find(string.lower(Reason), v, 1, true) then
            return true
        end
    end

    return false
end

function Actors.Launch(Test: Types.Test, Plan: any, ...: any): any
    local Session, Reason: string = Attempt(Test, Plan, ...)

    if Session then
        return Session
    end

    if Test.Definition.Name ~= "runonactor" then
        Test:Skip(`runonactor could not start code in an Actor: {Reason}`)
    end

    if IsInactive(Reason) then
        Test:Skip(`this executor accepts only an active Actor, and no active Actor was available: {Reason}`)
    end

    return Test:Fail("the source in the Actor", "it starts in a few seconds", Reason)
end

function Actors.Again(Test: Types.Test, Actor: any, Plan: any, ...: any): any
    local Report, Source: string = Actors.Prepare(Test, Plan)

    Report.Actor.Value = Actor
    Test:Need("runonactor")(Actor, Source, ...)

    return Report
end

function Actors.Finish(Test: Types.Test, Report: any): any
    local Done: boolean = Test:Until(function()
        return Report:GetAttribute("Done")
    end, 6)

    if not Report:GetAttribute("Started") then
        Test:Fail("the source that was sent to the state", "it starts in a few seconds", "it never started")
    end

    if not Done then
        Test:Fail("the source that was sent to the state", "it runs to its end", "it started, but it did not finish")
    end

    if Report:GetAttribute("NoActor") then
        Test:Skip("the code that runonactor started cannot enter a parallel phase. Correct runonactor first")
    end

    local Problem: string? = Report:GetAttribute("Problem")

    if Problem then
        Test:Fail("the source that was sent to the state", "it finishes with no error", `the error "{Problem}"`)
    end

    return Report
end

function Actors.Run(Test: Types.Test, Plan: any, ...: any): any
    local Report = Actors.Launch(Test, Plan, ...).Report

    if select("#", ...) > 1 and Report:GetAttribute("Count") == 1 then
        Test:Skip(
            "this executor passes only one extra value to the source. The docs of Volcano say so, and no standard says more"
        )
    end

    return Actors.Finish(Test, Report)
end

local function CheckParallel(Test: Types.Test, Report: any): ()
    if not Report:GetAttribute("HasMoved") then
        Test:Fail("task.desynchronize in the source", "no error", `the error "{Report:GetAttribute("Reason")}"`)
    end

    Test:True(Report:GetAttribute("IsParallel"), "Roblox refuses to write a property after task.desynchronize")
end

function Actors.CheckPhase(Test: Types.Test): ()
    CheckParallel(Test, Actors.Run(Test, ProofPlan))
end

function Actors.CheckHandles(Test: Types.Test, Handles: { any }): ()
    local Report, Source: string = Actors.Prepare(Test, ProofPlan)

    for _, v: any in Handles do
        pcall(Test.Target, v, Source)
    end

    CheckParallel(Test, Actors.Finish(Test, Report))
end

local function ActorWithSecret(Test: Types.Test): any
    local Worker = Actors.InLobby("Parallel.Worker")

    Test:Until(function(): any
        return not Worker or Worker:GetAttribute("Ran")
    end, 5)

    return Worker and Worker.Parent
end

function Actors.CheckSecret(Test: Types.Test): ()
    local Actor = ActorWithSecret(Test)

    Lobby.Need(Test, "an Actor with a value that the server knows")

    local Report = Actors.Finish(Test, Actors.Again(Test, Actor, ProofPlan))
    local Secret = Report:GetAttribute("Secret")

    if Secret == nil and not Report:GetAttribute("CanSearch") then
        Test:Skip("the source has its own shared table, and no getrenv or getgc to find the one of the game")
    end

    Test:Differs(Secret, nil, "shared.TestbedSecret in the Actor Parallel")
    Judge.CheckAnswer(Test, "Actor", Secret, "the value in the Actor")
end

Actors.NeedActor = Proof.Once(function(Test: Types.Test): string?
    if not Env.Find("runonactor") then
        return "only code in an Actor proves that this is about a real Actor, and this executor does not have runonactor"
    end

    local Actor, Report: any = ActorWithSecret(Test), nil

    if Actor then
        pcall(function(): ()
            Report = Actors.Again(Test, Actor, ProofPlan)
        end)
    else
        local Session = Attempt(Test, ProofPlan)

        Report = Session and Session.Report
    end

    Test:Until(function(): boolean
        return not Report or Report:GetAttribute("Done")
    end, 6)

    local IsActor: any = Report and Report:GetAttribute("IsParallel")

    if IsActor and Actor then
        local Secret = Report:GetAttribute("Secret")

        IsActor = Secret and Judge.Answer(Test, "Actor", Secret)
    end

    if IsActor then
        return nil
    end

    return "runonactor did not reach the Luau state of an Actor, so nothing proves that this is about a real Actor. Look at the result of runonactor first"
end)

function Actors.Hold(Test: Types.Test): any
    return Actors.Launch(Test, {
        Hold = true,
    })
end

function Actors.HoldNew(Test: Types.Test): any
    return Actors.Launch(Test, {
        Hold = true,
        Script = true,
    })
end

function Actors.WarmUp(Test: Types.Test): ()
    if Env.Find("runonactor") then
        Attempt(Test, {})
    end
end

function Actors.MarkShared(Test: Types.Test): string
    local Key: string = Values.RandomName(16)

    shared[Key], _G[Key] = true, true
    Test:Defer(function()
        shared[Key], _G[Key] = nil, nil
    end)

    return Key
end

return Actors
