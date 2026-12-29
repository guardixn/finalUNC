local Env = require("@finalUNC/Core/Env")
local Flight = require("@finalUNC/Core/Flight")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

local Teleport = {}

local StatePath: string = "finalUNC/finalUNC-teleport.txt"

local Paths: { [string]: string } = {
    Cleared = "finalUNC/finalUNC-teleport-cleared.txt",
    First = "finalUNC/finalUNC-teleport-first.txt",
    Second = "finalUNC/finalUNC-teleport-second.txt",
}

local LongestWaits: { any } = { { "First", 10 }, { "Second", 3 }, { "Cleared", 1 } }
local Last: any = nil

local function ReadText(Path: string): string?
    local Success: boolean, Text: any = pcall(Env.Resolve("readfile"), Path)

    return Success and type(Text) == "string" and Text or nil
end

local function Arrived(Token: string): boolean
    local Success: boolean, Data: any = pcall(function()
        return game:GetService("TeleportService"):GetLocalPlayerTeleportData()
    end)

    return Success and type(Data) == "table" and Data.Token == Token
end

local function HasRun(Name: string, Token: string): boolean
    return ReadText(Paths[Name]) == Token
end

local function Load(Test: Types.Test): any
    local Token: string?, Clear: string?, When: string? = string.match(ReadText(StatePath) or "", "^(%w+) (%l+) (%l+)$")

    if not Token or not Clear or not When then
        return false
    end

    local Result: { [string]: any } = {
        Clear = Clear,
        Happened = Arrived(Token),
    }

    for _, v: { any } in LongestWaits do
        Test:Until(function()
            return HasRun(v[1], Token)
        end, Result.Happened and v[2] or 0)
    end

    for Name: string in Paths do
        Result[Name] = HasRun(Name, Token) and When or nil
        Result.Happened = Result.Happened or Result[Name] ~= nil
    end

    return Result
end

local function LoadLast(Test: Types.Test): any
    if Last == nil then
        Last = Load(Test)
    end

    return Last
end

function Teleport.NeedProof(Test: Types.Test): ()
    local Results = LoadLast(Test)

    if not Results or Results.First ~= "late" then
        Test:Skip(
            "only a teleport proves that this is the real queue. Set Teleport = true in shared.finalUNC to test it"
        )
    end
end

function Teleport.Results(Test: Types.Test): any
    Test:Need("readfile")
    Test:Need("writefile")
    LoadLast(Test)

    if not Last then
        Test:Skip("the game rejoins after this run, then run finalUNC again to see the result")
    end

    if not Last.Happened then
        Test:Skip("the last teleport did not reach the game again, so nothing could run after it")
    end

    return Last
end

function Teleport.NewCode(): string
    return `-- {Values.RandomName(20)}`
end

local function ReadQueue(): { string }?
    local Success: boolean, List: any = pcall(Env.Resolve("getteleportqueue"))

    if not Success or type(List) ~= "table" then
        return nil
    end

    local Codes: { string } = {}

    for _, v: any in List do
        if type(v) ~= "string" then
            return nil
        end

        table.insert(Codes, v)
    end

    return Codes
end

local function SaveQueue(Queue: any, Clear: any): { string }?
    local Saved: { string }? = ReadQueue()

    if not Queue or not Clear or not Saved then
        return nil
    end

    local Probe: string = Teleport.NewCode()

    pcall(Queue, Probe)

    return table.find(ReadQueue() or {}, Probe) and Saved or nil
end

local function Refill(Queue: any, Saved: { string }?): ()
    local Left: { string }? = ReadQueue()

    if not Saved or not Left or #Left > 0 then
        return
    end

    for _, v: string in Saved do
        Queue(v)
    end
end

function Teleport.Keep(Test: Types.Test): boolean
    local Queue: any, Clear: any = Env.Find("queueonteleport"), Env.Find("clearqueueonteleport")
    local Saved: { string }? = SaveQueue(Queue, Clear)

    if not Saved then
        return false
    end

    Test:Defer(function()
        Clear()
        Refill(Queue, Saved)
    end)

    return true
end

function Teleport.Protect(Test: Types.Test): ()
    Test:Need("getteleportqueue")
    Test:Need("queueonteleport")
    Test:Need("clearqueueonteleport")

    if not Teleport.Keep(Test) then
        Test:Skip(
            "getteleportqueue does not show new code, so the queued code of the user could not be saved before the queue is cleared"
        )
    end
end

function Teleport.Find(Test: Types.Test, Code: string): number?
    local List = Test:Runs("getteleportqueue", Test:Need("getteleportqueue"))

    Test:Type(List, "table", "the result of getteleportqueue")

    for Position: any, v: any in List do
        if type(v) == "string" and string.find(v, Code, 1, true) then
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
        return "this executor has no queueonteleport, so there was no teleport", State
    end

    local Success: boolean, Saved: { string }? = true, SaveQueue(Queue, Clear)

    if type(Clear) == "function" then
        if not Saved and not IsAllowed() then
            return "you stopped the teleport, and the queued code was not removed", State
        end

        Success = pcall(Queue, Script(Paths.Cleared, Token))
        State = pcall(Clear) and "ran" or "failed"
        pcall(Refill, Queue, Saved)
    end

    Success = Success and pcall(Queue, Script(Paths.First, Token)) and pcall(Queue, Script(Paths.Second, Token))

    return not Success and "queueonteleport raised an error, so there was no teleport" or nil, State, Saved
end

local function Empty(Saved: { string }?): ()
    pcall((Env.Find("clearqueueonteleport")))
    pcall(Refill, Env.Find("queueonteleport"), Saved)
end

local function Rejoin(Token: string): string?
    local Service = game:GetService("TeleportService")
    local Problem: string?
    local Failed: RBXScriptConnection = Service.TeleportInitFailed:Connect(function(_: any, Result: any)
        Problem = `Roblox refused the teleport: {tostring(Result)}`
    end)

    local Success: boolean = pcall(function()
        Service:Teleport(game.PlaceId, game:GetService("Players").LocalPlayer, {
            Token = Token,
        })
    end)

    local Deadline: number = os.clock() + 15

    while Success and not Problem and os.clock() < Deadline do
        task.wait()
    end

    Failed:Disconnect()

    return not Success and "the call of TeleportService:Teleport raised an error" or Problem
end

function Teleport.Launch(): (boolean, string)
    local Write: any = Env.Resolve("writefile")

    if type(Write) ~= "function" or type(Env.Resolve("readfile")) ~= "function" or not Flight.PrepareFolder() then
        return false, "the teleport checks need writefile, readfile and makefolder"
    end

    if Last == nil then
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
        Problem = ReadText(StatePath) ~= Text and "the file for the result could not be written" or Rejoin(Token)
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
