local Env = require("@finalUNC/Shared/Env")
local Instances = require("@finalUNC/Support/Instances/Instances")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type SourceName = "Lobby" | "New" | "Script" | "Game"
type Failure = {
    Reason: string,
    Owner: string,
    Users: { [Types.Case]: Types.Test },
}

export type Plan = {
    Body: string?,
    Uses: string?,
    Channel: (number | string)?,
    NeedsActor: boolean?,
    Values: { [string]: any }?,
    Hold: boolean?,
    Script: boolean?,
}
export type Session = {
    Actor: Actor,
    Report: Folder,
    Source: SourceName,
}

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

local PhasePlan: Plan = {
    Body = [[local HasMoved, Reason = pcall(task.desynchronize)
    local IsParallel = HasMoved and IsInParallelPhase()
    pcall(task.synchronize)
    Report:SetAttribute("HasMoved", HasMoved)
    Report:SetAttribute("Reason", tostring(Reason))
    Report:SetAttribute("IsParallel", IsParallel)]],
}

local ProofPlan: Plan = {
    Body = [[local Actor, Connection = Report.Actor.Value, nil
    local IsBound = pcall(function()
        Connection = Actor:BindToMessage(Report.Name, function(Text)
            Connection:Disconnect()
            Report:SetAttribute("Answer", Text)
        end)
    end)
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
    Report:SetAttribute("IsBound", IsBound)
    Report:SetAttribute("Secret", Secret)
    Report:SetAttribute("CanSearch", getrenv ~= nil or getgc ~= nil)]],
}

local Seconds: { [SourceName]: number } = {
    Lobby = 2,
    New = 3,
    Script = 4,
    Game = 2,
}

local InactiveWords: { string } = { "active", "no state", "not ready", "not running", "initialized" }
local WorkingSource: SourceName? = nil
local HasScriptFailed: boolean = false
local LastFailure: Failure? = nil

local function FindInActor(Name: string): string
    return `local Target = Find("{table.concat(Env.NamesOf(Name), '", "')}")`
end

local function SetupOf(Plan: Plan): string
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

function Actors.Prepare(Test: Types.Test, Plan: Plan, Actor: Actor?): (Folder, string)
    local Report = Test:Make("Folder", {
        Name = Values.RandomName(16),
        Parent = workspace,
    })

    Test:Make("ObjectValue", {
        Name = "Actor",
        Value = Actor,
        Parent = Report,
    })
    Report:SetAttribute("Channel", Plan.Channel)

    for Key: string, Value: any in Plan.Values or {} do
        Report:SetAttribute(Key, Value)
    end

    if Plan.Hold then
        Report:SetAttribute("Hold", true)
        Test:Defer(function(): ()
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

function Actors.InLobby(Name: string): Actor?
    local Found: Instance? = Lobby.Find("Scripts", `Actors.{Name}`)

    return Found and Found:IsA("Actor") and Found or nil
end

function Actors.NeedInLobby(Test: Types.Test, Name: string): Actor
    local Found: Instance =
        Lobby.NeedFixture(Test, "Scripts", `Actors.{Name}`, "Actors that surely run scripts of the game")

    return Found:IsA("Actor") and Found or Test:Unproven(`this version of the finalUNC lobby has no Actor {Name}`)
end

local function NewActor(Test: Types.Test): Actor
    return Test:Make("Actor", {
        Name = Values.RandomName(16),
    })
end

local function NewActorWithScript(Test: Types.Test): Actor?
    local Player: Player? = game:GetService("Players").LocalPlayer
    local Container: Instance? = Player
        and (Player:FindFirstChildOfClass("PlayerScripts") or Player:FindFirstChildOfClass("PlayerGui"))

    if not Container then
        return nil
    end

    local Actor = NewActor(Test)

    Instance.new("LocalScript").Parent = Actor
    Actor.Parent = Container
    task.wait()
    task.wait()

    return Actor
end

local function FindActorOfGame(): Actor?
    local Success: boolean, List: any = pcall((Env.Find("getactors")))

    for _, v: Instance in Success and type(List) == "table" and List or {} do
        if typeof(v) ~= "Instance" or not v:IsA("Actor") or not v:IsDescendantOf(game) then
            continue
        end

        if v:FindFirstChildWhichIsA("LuaSourceContainer", true) then
            return v
        end
    end

    return nil
end

local Sources: { [SourceName]: (Test: Types.Test) -> Actor? } = {
    Lobby = function(): Actor?
        return Actors.InLobby("Messages")
    end,
    New = function(Test: Types.Test): Actor?
        local Actor = NewActor(Test)

        Actor.Parent = workspace

        return Actor
    end,
    Script = NewActorWithScript,
    Game = FindActorOfGame,
}

local function TrySource(Test: Types.Test, Name: SourceName, Plan: Plan, ...: any): (Session?, string?)
    local Actor: Actor?, Run = Sources[Name](Test), Test:Need("runonactor")

    if not Actor then
        return nil, nil
    end

    local Report, Source: string = Actors.Prepare(Test, Plan, Actor)
    local Deadline: number = os.clock() + Seconds[Name] + (WorkingSource and 3 or 0)
    local Patience: number = Name == "Script" and 0.5 or Seconds[Name]
    local Problem: string? = nil

    repeat
        local Success: boolean, Result: unknown = pcall(Run, Actor, Source, ...)

        Problem = not Success and tostring(Result) or nil

        if
            Test:Until(function(): unknown
                return Report:GetAttribute("Started")
            end, Success and Patience or 0.25)
        then
            local Session: Session = {
                Actor = Actor,
                Report = Report,
                Source = Name,
            }

            return Session, nil
        end
    until os.clock() >= Deadline or not Success and Name ~= "Script"

    if Name == "New" or Name == "Script" then
        Actor:Destroy()
    end

    return nil, Problem
end

local function Order(Plan: Plan): { SourceName }
    if Plan.Script and not HasScriptFailed and WorkingSource ~= "Game" then
        return { "Script", "New", "Lobby", "Game" }
    elseif WorkingSource then
        return { WorkingSource }
    end

    return { "Lobby", "New", "Script", "Game" }
end

local function KnownFailure(Test: Types.Test): Failure?
    local Failure: Failure? = LastFailure
    local IsSecondRun: boolean = Failure ~= nil and (Failure.Users[Test.Case] or Test) ~= Test

    if not Failure or IsSecondRun then
        return nil
    end

    return (Failure.Owner == "runonactor" or Test.Definition.Name ~= "runonactor") and Failure or nil
end

local function Attempt(Test: Types.Test, Plan: Plan, ...: any): (Session?, string)
    local Failure: Failure? = KnownFailure(Test)

    if Failure then
        Failure.Users[Test.Case] = Test

        return nil, Failure.Reason
    end

    local Reason: string = WorkingSource == "Game" and "no active Actor is left in the game"
        or "the source never started"

    for _, Name: SourceName in Order(Plan) do
        local Session: Session?, Problem: string? = TrySource(Test, Name, Plan, ...)

        if Session then
            LastFailure = nil

            if not Plan.Script or Name == "Game" then
                WorkingSource = Name
            end

            return Session, ""
        end

        HasScriptFailed = HasScriptFailed or Plan.Script == true and Name == "Script"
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

function Actors.Launch(Test: Types.Test, Plan: Plan, ...: any): Session
    Test:Need("runonactor")

    local Session: Session?, Reason: string = Attempt(Test, Plan, ...)

    if Session then
        return Session
    elseif Test.Definition.Name ~= "runonactor" then
        return Test:Skip(`runonactor could not start code in an Actor: {Reason}`)
    elseif IsInactive(Reason) then
        return Test:Skip(`this executor accepts only an active Actor, and no active Actor was available: {Reason}`)
    end

    return Test:Fail("the source in the Actor", "it starts in a few seconds", Reason)
end

function Actors.Again(Test: Types.Test, Actor: Actor, Plan: Plan, ...: any): Folder
    local Report, Source: string = Actors.Prepare(Test, Plan, Actor)

    Test:Need("runonactor")(Actor, Source, ...)

    return Report
end

local function WaitForEnd(Test: Types.Test, Report: Folder): boolean
    return Test:Until(function(): unknown
        return Report:GetAttribute("Done")
    end, 6)
end

function Actors.Finish(Test: Types.Test, Report: Folder): Folder
    local What: string, IsDone: boolean = "the source that was sent to the state", WaitForEnd(Test, Report)
    local Problem: unknown = Report:GetAttribute("Problem")

    if not Report:GetAttribute("Started") then
        Test:Fail(What, "it starts in a few seconds", "it never started")
    elseif not IsDone then
        Test:Fail(What, "it runs to its end", "it started, but it did not finish")
    elseif Report:GetAttribute("NoActor") then
        Test:Skip("the code that runonactor started cannot enter a parallel phase. Correct runonactor first")
    elseif Problem then
        Test:Fail(What, "it finishes with no error", `the error "{tostring(Problem)}"`)
    end

    return Report
end

function Actors.Run(Test: Types.Test, Plan: Plan, ...: any): Folder
    local Report: Folder = Actors.Launch(Test, Plan, ...).Report

    if select("#", ...) > 1 and Report:GetAttribute("Count") == 1 then
        Test:Skip(
            "this executor passes only one extra value to the source. The docs of Volcano say so, and no standard says more"
        )
    end

    return Actors.Finish(Test, Report)
end

local function CheckParallel(Test: Types.Test, Report: Folder): ()
    if not Report:GetAttribute("HasMoved") then
        Test:Fail("task.desynchronize in the source", "no error", `the error "{Report:GetAttribute("Reason")}"`)
    end

    Test:True(Report:GetAttribute("IsParallel"), "Roblox refuses to write a property after task.desynchronize")
end

function Actors.CheckPhase(Test: Types.Test): ()
    CheckParallel(Test, Actors.Run(Test, PhasePlan))
end

function Actors.CheckHandles(Test: Types.Test, Handles: { any }): ()
    local Report, Source: string = Actors.Prepare(Test, PhasePlan)

    for _, v: any in Handles do
        pcall(Test.Target, v, Source)
    end

    CheckParallel(Test, Actors.Finish(Test, Report))
end

local function ActorWithSecret(Test: Types.Test): Actor?
    local Worker: LocalScript? = Lobby.Find("Scripts", "Actors.Parallel.Worker")

    Test:Until(function(): unknown
        return not Worker or Worker:GetAttribute("Ran")
    end, 5)

    return Actors.InLobby("Parallel")
end

local function GetsMessage(Test: Types.Test, Actor: Actor, Report: Folder): boolean
    if not Report:GetAttribute("IsBound") then
        return false
    end

    local Text: string = Instances.Real(Test, game:GetService("HttpService")):GenerateGUID(false)

    Actor:SendMessage(Report.Name, Text)

    return Test:Until(function(): boolean
        return Report:GetAttribute("Answer") == Text
    end, 2)
end

function Actors.CheckSecret(Test: Types.Test): ()
    Lobby.Need(Test, "an Actor with a value that the server knows")

    local Actor: Actor = ActorWithSecret(Test) or Actors.NeedInLobby(Test, "Parallel")
    local Report: Folder = Actors.Finish(Test, Actors.Again(Test, Actor, ProofPlan))
    local Secret: unknown = Report:GetAttribute("Secret")

    if not Secret and not Report:GetAttribute("CanSearch") and GetsMessage(Test, Actor, Report) then
        Test:Skip("the source has its own shared table, and no getrenv or getgc to find the one of the game")
    end

    Test:Differs(Secret, nil, "shared.TestbedSecret in the Actor Parallel")
    Judge.CheckAnswer(Test, "Actor", Secret, "the value in the Actor")
end

local function StartProof(Test: Types.Test): (Actor?, Folder?)
    local Actor: Actor? = ActorWithSecret(Test)

    if Actor then
        local Success: boolean, Report: any = pcall(function(): Folder
            return Actors.Again(Test, Actor, ProofPlan)
        end)

        return Actor, Success and Report or nil
    end

    local Session: Session? = Attempt(Test, ProofPlan)

    return Session and Session.Actor, Session and Session.Report
end

local function FindDoubt(Test: Types.Test): string?
    local Actor: Actor?, Report: Folder? = StartProof(Test)

    if not Actor or not Report or not WaitForEnd(Test, Report) then
        return "runonactor did not run code in an Actor, so nothing proves that this is about a real Actor. Look at the result of runonactor first"
    end

    local Secret: unknown = Report:GetAttribute("Secret")

    if GetsMessage(Test, Actor, Report) then
        return nil
    elseif Secret ~= nil and Lobby.Exists() and Judge.Answer(Test, "Actor", Secret) then
        return nil
    end

    return "the code of runonactor did not get a message that Actor:SendMessage sent, so nothing proves that this is about a real Actor"
end

local ReadDoubt = Proof.Shared(function(Test: Types.Test): { Text: string? }
    return {
        Text = FindDoubt(Test),
    }
end)

function Actors.NeedActor(Test: Types.Test): ()
    if not Env.Find("runonactor") then
        Test:Skip(
            "only code in an Actor proves that this is about a real Actor, and this executor does not have runonactor"
        )
    end

    local Doubt: string? = ReadDoubt(Test).Text

    if Doubt and Lobby.Exists() then
        Test:Skip(Doubt)
    elseif Doubt then
        Test:Unproven(`{Doubt}. The finalUNC lobby has a second proof`)
    end
end

function Actors.Hold(Test: Types.Test): Session
    return Actors.Launch(Test, {
        Hold = true,
    })
end

function Actors.HoldNew(Test: Types.Test): Session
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
    Test:Defer(function(): ()
        shared[Key], _G[Key] = nil, nil
    end)

    return Key
end

return Actors
