local Env: {[string]: any} = Import("Core/Env")
local GameModules: {[string]: any} = Import("Support/GameModules")
local Lobby: {[string]: any} = Import("Support/Lobby")
local Witness: {[string]: any} = Import("Support/Witness")

local Judge: {[string]: any} = {}

local MostAnswers: number = 5
local PageCount: number = 10

local function Ask(Test: any, ...: any): any
    local Remote: any = Lobby.NeedFixture(Test, "Shared", "Remotes.Judge", "a server that can judge this")
    local Vault: any = Lobby.NeedFixture(Test, "Scripts", "Vault", "a script that hides values")

    if not Test:Until(function(): any
        return Vault:GetAttribute("Ran")
    end, 5) then
        Test:Skip("the lobby has no session values. Join again, and start the executor after the game has loaded")
    end

    local Verdict: any, Reason: string? = Remote:InvokeServer(...)

    if Verdict == nil then
        Test:Skip(Reason or "the server has no verdict for this task")
    end

    return Verdict
end

local function Count(Test: any, Name: string): number
    return Ask(Test, "Count", Name)
end

function Judge.NeedSession(Test: any): ()
    Count(Test, "Judge")
end

function Judge.Answer(Test: any, Task: string, Value: any): boolean
    return Ask(Test, "Answer", Task, Value)
end

function Judge.HasAnswer(Test: any, Task: string, Values: {any}): boolean
    for Position: number, v: any in Values do
        if Position <= MostAnswers and Judge.Answer(Test, Task, v) then
            return true
        end
    end

    return false
end

function Judge.CheckAnswer(Test: any, Task: string, Value: any, What: string): ()
    Test:True(Judge.Answer(Test, Task, Value), `the server of the lobby knows {What}`)
end

function Judge.Find(List: {[any]: any}, Task: string): string?
    for _, v: any in List do
        if type(v) == "string" and string.find(v, `^{Task}%-%x+$`) then
            return v
        end
    end

    return nil
end

local function Look(Task: string): ()
    Lobby.Find("Shared", "Objects.Witness"):Invoke(Task)
end

function Judge.Mark(Test: any, Task: string): string
    Judge.NeedSession(Test)
    Look(Task)

    return Ask(Test, "Mark", Task)
end

function Judge.Seen(Test: any, Task: string): boolean
    Look(Task)

    return Ask(Test, "Seen", Task)
end

function Judge.CheckEffect(Test: any, Task: string, Change: (string) -> (), Undo: (() -> ())?): ()
    local Mark: string = Judge.Mark(Test, Task)

    if Undo then
        Test:Defer(Undo)
    end

    Change(Mark)
    Test:True(Judge.Seen(Test, Task), "a game script gets the new value when it uses the function")
end

function Judge.WaitFor(IsDone: () -> boolean): boolean
    for _ = 1, 12 do
        if IsDone() then
            return true
        end

        task.wait(0.25)
    end

    return false
end

function Judge.Reaches(Test: any, Counter: string, Action: () -> ()): boolean
    local Before: number = Count(Test, Counter)

    Action()

    return Judge.WaitFor(function(): boolean
        return Count(Test, Counter) > Before
    end)
end

local function RequireInGame(Test: any, Module: any): any
    local Game: any, Result: any = Witness.Game(Test), nil

    Witness.Run(Test, function(): ()
        Result = Game.require(Module)
    end)

    return Result
end

function Judge.Sealed(Test: any): any
    local What: string = "game functions with values that only the server knows"
    local Module: any = Lobby.NeedFixture(Test, "Shared", "Modules.Sealed", What)

    Judge.NeedSession(Test)

    return RequireInGame(Test, Module)
end

function Judge.Pages(Test: any): {any}
    local Pages: {any} = {}

    for Position = 1, PageCount do
        Pages[Position] = Lobby.NeedFixture(Test, "Gui", `Pages.{Position}`, "modules that differ only in a secret word")
    end

    return Pages
end

function Judge.PageFunctions(Test: any): {any}
    local Functions: {any} = {}

    for Position: number, v: any in Judge.Pages(Test) do
        Functions[Position] = RequireInGame(Test, v)
    end

    return Functions
end

local function FindWord(Value: any, Pattern: string): string?
    for _, v: any in next, (type(Value) == "table" and Value or {Value}) do
        local Word: string? = type(v) == "string" and string.match(v, Pattern) or nil

        if Word then
            return Word
        end
    end

    return nil
end

function Judge.CheckPages(Test: any, Pages: {any}, Read: (any) -> any): ()
    local Words: {string} = {}

    for Position: number, v: any in Pages do
        local Word: string? = FindWord(Read(v), "Testbed(%u%l+)")

        if not Word then
            Test:Fail(`the result for page {Position}`, "a text that starts with Testbed", "no such text")
        end

        Words[Position] = Word or ""
    end

    Judge.CheckAnswer(Test, "Pages", table.concat(Words, " "), "the ten words of the pages in this order")
end

function Judge.NeedDefault(Test: any, ModuleName: string, ParentName: string, Name: string): (any, any)
    local Module: any = GameModules.FindDefault(ModuleName, ParentName)
    local Class: any = Module and RequireInGame(Test, Module)
    local Function: any = Env.Read(Class, Name)

    if type(Function) ~= "function" then
        Test:Unproven(`this game does not have the default Roblox module {ModuleName} with the function {Name}`)
    end

    return Function, Class
end

local function CheckText(Test: any, Read: (any) -> any, Function: any, Text: string, Name: string): ()
    Test:True(FindWord(Read(Function), Text) ~= nil, `the result has the text "{Text}" of the default function {Name}`)
end

function Judge.CheckGameText(Test: any, Read: (any) -> any): ()
    if Lobby.Exists() then
        Judge.CheckPages(Test, Judge.PageFunctions(Test), Read)
        return
    end

    local Function: any = Judge.NeedDefault(Test, "BaseOcclusion", "CameraModule", "GetOcclusionMode")

    CheckText(Test, Read, Function, "BaseOcclusion Get", "BaseOcclusion:GetOcclusionMode")
end

function Judge.CheckInnerText(Test: any, Read: (any) -> any): ()
    if Lobby.Exists() then
        Judge.CheckPages(Test, Judge.PageFunctions(Test), Read)
        return
    end

    local Function: any = Judge.NeedDefault(Test, "FlagUtil", "CommonUtils", "getUserFlag")

    CheckText(Test, Read, Function, "IsUserFeatureEnabled", "FlagUtil.getUserFlag")
end

return Judge