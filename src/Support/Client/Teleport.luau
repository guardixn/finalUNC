local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Flight = require("@finalUNC/Session/Flight")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Queue = ExecutorTypes.Of<"queueonteleport">
type Clear = ExecutorTypes.Of<"clearqueueonteleport">
type File = "First" | "Second" | "Cleared"

export type Results = {
    Clear: string,
    Happened: boolean,
    First: string?,
    Second: string?,
    Cleared: string?,
}

local Teleport = {}

local StatePath: string = "finalUNC/finalUNC-teleport.txt"

local Paths: { [File]: string } = {
    Cleared = "finalUNC/finalUNC-teleport-cleared.txt",
    First = "finalUNC/finalUNC-teleport-first.txt",
    Second = "finalUNC/finalUNC-teleport-second.txt",
}

local LongestWaits: { [File]: number } = {
    First = 10,
    Second = 3,
    Cleared = 1,
}

local HasLoaded: boolean, Last: Results? = false, nil

local function ReadText(Path: string): string?
    local Success: boolean, Text: unknown = pcall(Env.Resolve("readfile"), Path)

    return Success and type(Text) == "string" and Text or nil
end

local function Arrived(Token: string): boolean
    local Success: boolean, Data: any = pcall(function(): any
        return game:GetService("TeleportService"):GetLocalPlayerTeleportData()
    end)

    return Success and type(Data) == "table" and Data.Token == Token
end

local function HasRun(Name: File, Token: string): boolean
    return ReadText(Paths[Name]) == Token
end

local function Load(Test: Types.TestBase): Results?
    local Token: string?, Clear: string?, When: string? = string.match(ReadText(StatePath) or "", "^(%w+) (%l+) (%l+)$")

    if not Token or not Clear or not When then
        return nil
    end

    local HasArrived: boolean = Arrived(Token)

    local function ReadTime(Name: File): string?
        local Found: boolean = Test:Until(function(): boolean
            return HasRun(Name, Token)
        end, HasArrived and LongestWaits[Name] or 0)

        return Found and When or nil
    end

    local First: string?, Second: string?, Cleared: string? = ReadTime("First"), ReadTime("Second"), ReadTime("Cleared")

    return {
        Clear = Clear,
        Happened = HasArrived or First ~= nil or Second ~= nil or Cleared ~= nil,
        First = First,
        Second = Second,
        Cleared = Cleared,
    }
end

local function LoadLast(Test: Types.TestBase): Results?
    if not HasLoaded then
        Last = Load(Test)
        HasLoaded = true
    end

    return Last
end

function Teleport.NeedProof(Test: Types.TestBase): ()
    local Results: Results? = LoadLast(Test)

    if not Results or Results.First ~= "late" then
        Test:Skip(
            "only a teleport proves that this is the real queue. Set Teleport = true in shared.finalUNC to test it"
        )
    end
end

function Teleport.Results(Test: Types.TestBase): Results
    Test:Need("readfile")
    Test:Need("writefile")

    local Results: Results = LoadLast(Test)
        or Test:Skip("the game rejoins after this run, then run finalUNC again to see the result")

    if not Results.Happened then
        Test:Skip("the last teleport did not reach the game again, so nothing could run after it")
    end

    return Results
end

function Teleport.NewCode(): string
    return `-- {Values.RandomName(20)}`
end

local function ReadQueue(): { string }?
    local Success: boolean, List: unknown = pcall(Env.Resolve("getteleportqueue"))

    if not Success or type(List) ~= "table" then
        return nil
    end

    local Codes: { string } = {}

    for _, v: unknown in next, List do
        if type(v) ~= "string" then
            return nil
        end

        table.insert(Codes, v)
    end

    return Codes
end

local function SaveQueue(Queue: Queue?, Clear: Clear?): { string }?
    local Saved: { string }? = ReadQueue()

    if not Queue or not Clear or not Saved then
        return nil
    end

    local Probe: string = Teleport.NewCode()

    pcall(Queue, Probe)

    return table.find(ReadQueue() or {}, Probe) and Saved or nil
end

local function Refill(Queue: Queue, Saved: { string }?): ()
    local Left: { string }? = ReadQueue()

    if not Saved or not Left or #Left > 0 then
        return
    end

    for _, v: string in Saved do
        Queue(v)
    end
end

function Teleport.Keep(Test: Types.TestBase): boolean
    local Queue, Clear = Test:Find("queueonteleport"), Test:Find("clearqueueonteleport")
    local Saved: { string }? = SaveQueue(Queue, Clear)

    if not Queue or not Clear or not Saved then
        return false
    end

    Test:Defer(function(): ()
        Clear()
        Refill(Queue, Saved)
    end)

    return true
end

function Teleport.Protect(Test: Types.TestBase): ()
    Test:Need("getteleportqueue")
    Test:Need("queueonteleport")
    Test:Need("clearqueueonteleport")

    if not Teleport.Keep(Test) then
        Test:Skip(
            "getteleportqueue does not show new code, so the queued code of the user could not be saved before the queue is cleared"
        )
    end
end

function Teleport.Find(Test: Types.TestBase, Code: string): number?
    local List = Test:Type(
        Test:Runs("getteleportqueue", Test:Need("getteleportqueue")),
        "table",
        "the result of getteleportqueue"
    )

    for Position: unknown, v: unknown in next, List do
        if type(Position) == "number" and type(v) == "string" and string.find(v, Code, 1, true) then
            return Position
        end
    end

    return nil
end

local function Script(Path: string, Token: string): string
    return `writefile("{Path}", "{Token}")`
end

local function IsAllowed(): boolean
    warn(
        "finalUNC: the game rejoins in 10 seconds. This executor cannot show the code that waits for the next teleport, so the test REMOVES it, also the code of other scripts. To stop this, leave the game now or run: shared.finalUNC.Teleport = false"
    )

    local Deadline: number = os.clock() + 10

    repeat
        task.wait()

        if type(shared.finalUNC) ~= "table" or shared.finalUNC.Teleport ~= true then
            return false
        end
    until os.clock() >= Deadline

    return true
end

local function Fill(Token: string): (string?, string, { string }?)
    local Queue: any, Clear: any = Env.Find("queueonteleport"), Env.Find("clearqueueonteleport")
    local State: string = "none"

    if type(Queue) ~= "function" then
        return "this executor has no queueonteleport, so there was no teleport", State, nil
    end

    local Success: boolean, Saved: { string }? = true, SaveQueue(Queue, Clear)

    if type(Clear) == "function" then
        if not Saved and not IsAllowed() then
            return "you stopped the teleport, and the queued code was not removed", State, nil
        end

        Success = pcall(Queue, Script(Paths.Cleared, Token))
        State = pcall(Clear) and "ran" or "failed"
        pcall(Refill, Queue, Saved)
    end

    Success = Success and pcall(Queue, Script(Paths.First, Token)) and pcall(Queue, Script(Paths.Second, Token))

    local Problem: string? = nil

    if not Success then
        Problem = "queueonteleport raised an error, so there was no teleport"
    end

    return Problem, State, Saved
end

local function Empty(Saved: { string }?): ()
    pcall((Env.Find("clearqueueonteleport")))
    pcall(Refill, Env.Find("queueonteleport"), Saved)
end

-- Gives back a problem. After a teleport that works, the game closes and nothing comes back
function Teleport.Go(PlaceId: number, Data: any): string?
    local Service, Player = game:GetService("TeleportService"), game:GetService("Players").LocalPlayer
    local Problem: string?, Deadline: number = nil, os.clock() + 12
    local Connections: { RBXScriptConnection } = {
        Service.TeleportInitFailed:Connect(function(_: Player, Result: Enum.TeleportResult): ()
            Problem = `Roblox refused the teleport: {tostring(Result)}`
        end),
        Player.OnTeleport:Connect(function(State: Enum.TeleportState): ()
            if State == Enum.TeleportState.Failed then
                Problem = Problem or "Roblox stopped the teleport"
            else
                Deadline = os.clock() + 20
            end
        end),
    }

    local Success: boolean = pcall(function(): ()
        Service:Teleport(PlaceId, Player, Data)
    end)

    while Success and not Problem and os.clock() < Deadline do
        task.wait()
    end

    for _, v: RBXScriptConnection in Connections do
        v:Disconnect()
    end

    if not Success then
        return "the call of TeleportService:Teleport raised an error"
    end

    return Problem or "nothing happened"
end

function Teleport.Launch(): (boolean, string)
    local Write: any = Env.Resolve("writefile")

    if type(Write) ~= "function" or type(Env.Resolve("readfile")) ~= "function" or not Flight.PrepareFolder() then
        return false, "the teleport checks need writefile, readfile and makefolder"
    end

    if not HasLoaded then
        return false, "no teleport check was part of this run"
    end

    if Last then
        pcall(Write, StatePath, "finished")
        return false, "this run used the result of the last teleport. Run finalUNC again to start a new one"
    end

    if game.PlaceId == 0 or not game:GetService("Players").LocalPlayer then
        return false, "this game has no place to rejoin"
    end

    local Token: string = Values.RandomText(20)
    local Problem: string?, State: string, Saved: { string }? = Fill(Token)

    if not Problem then
        task.wait(1)

        local Text: string =
            `{Token} {State} {(HasRun("First", Token) or HasRun("Second", Token)) and "early" or "late"}`

        pcall(Write, StatePath, Text)

        if ReadText(StatePath) == Text then
            Problem = Teleport.Go(game.PlaceId, { Token = Token })
        else
            Problem = "the file for the result could not be written"
        end
    end

    if Problem then
        if State ~= "none" then
            Empty(Saved)
        end

        pcall(Write, StatePath, "finished")
        return false, Problem
    end

    return true, "the game is rejoining. Run finalUNC again after it to see the result"
end

return Teleport
