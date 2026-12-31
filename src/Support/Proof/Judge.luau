local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Function = ExecutorTypes.Function

local Judge = {}

local MostAnswers: number = 5
local PageCount: number = 10

local function NeedVault(Test: Types.TestBase): ()
    local Vault: LocalScript = Lobby.NeedFixture(Test, "Scripts", "Vault", "a script that hides values")

    if not Test:Until(function(): unknown
        return Vault:GetAttribute("Ran")
    end, 5) then
        Test:Skip("the lobby has no session values. Join again, and start the executor after the game has loaded")
    end
end

local function Ask(Test: Types.TestBase, ...: any): any
    local Remote: RemoteFunction = Lobby.NeedFixture(Test, "Shared", "Remotes.Judge", "a server that can judge this")

    NeedVault(Test)

    local Verdict, Reason: string? = Remote:InvokeServer(...)

    if Verdict == nil then
        Test:Skip(Reason or "the server has no verdict for this task")
    end

    return Verdict
end

local function Count(Test: Types.TestBase, Name: string): number
    return Ask(Test, "Count", Name)
end

local function ExpectNo(Test: Types.TestBase, Question: string, Verdict: unknown): ()
    if Verdict ~= false then
        Test:Fail(
            `the answer of the lobby server to {Question}`,
            "false",
            "another answer, so something in this game changes the answers of the server"
        )
    end
end

function Judge.NeedSession(Test: Types.TestBase): ()
    Count(Test, "Judge")
end

function Judge.Answer(Test: Types.TestBase, Task: string, Value: unknown): boolean
    local IsRight: boolean = Ask(Test, "Answer", Task, Value)

    if IsRight then
        ExpectNo(Test, "a wrong value", Ask(Test, "Answer", Task, `{Task}-{Values.RandomText(12)}`))
    end

    return IsRight
end

function Judge.CheckReply(Test: Types.TestBase, Task: string, Fetch: (Code: string) -> string): ()
    local Code: string = Ask(Test, "Mark", Task)
    local Proof: string = Fetch(Code)

    Test:True(Ask(Test, "Answer", Task, `{Code} {Proof}`), "the server of the lobby takes the reply")
end

function Judge.HasAnswer(Test: Types.TestBase, Task: string, Candidates: { any }): boolean
    for Position: number, v: unknown in Candidates do
        if Position <= MostAnswers and Judge.Answer(Test, Task, v) then
            return true
        end
    end

    return false
end

function Judge.CheckAnswer(Test: Types.TestBase, Task: string, Value: unknown, What: string): ()
    Test:True(Judge.Answer(Test, Task, Value), `the server of the lobby knows {What}`)
end

function Judge.Find(List: ExecutorTypes.Table, Task: string): string?
    for _, v: unknown in List do
        if type(v) == "string" and string.find(v, `^{Task}%-%x+$`) then
            return v
        end
    end

    return nil
end

local function Look(Task: string): ()
    local Witness: BindableFunction? = Lobby.Find("Shared", "Objects.Witness")

    if Witness then
        Witness:Invoke(Task)
    end
end

function Judge.Mark(Test: Types.TestBase, Task: string): string
    NeedVault(Test)
    Look(Task)

    local Mark: string = Ask(Test, "Mark", Task)

    ExpectNo(Test, "a change that nobody made yet", Ask(Test, "Seen", Task))

    return Mark
end

function Judge.Seen(Test: Types.TestBase, Task: string): boolean
    Look(Task)

    return Ask(Test, "Seen", Task)
end

function Judge.CheckEffect(Test: Types.TestBase, Task: string, Change: (string) -> (), Undo: (() -> ())?): ()
    local Mark: string = Judge.Mark(Test, Task)

    if Undo then
        Test:Defer(Undo)
    end

    Change(Mark)
    Test:True(Judge.Seen(Test, Task), "a game script gets the new value when it uses the function")
end

function Judge.CheckFrozen(Test: Types.TestBase, Unlock: (Table: ExecutorTypes.Table) -> ()): ()
    local Frozen: any = Test:Type(Judge.Sealed(Test).Frozen, "table", "the frozen table of the script Vault")

    Judge.CheckEffect(Test, "WriteFrozen", function(Mark: string): ()
        Test:Runs("the call with a frozen table of the game", Unlock, Frozen)
        Test:Runs("a write to the table", Env.NewIndex, Frozen, "Value", Mark)
    end, function(): ()
        if not table.isfrozen(Frozen) then
            Frozen.Value = "plain"
            table.freeze(Frozen)
        end
    end)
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

function Judge.CheckServerText(
    Test: Types.TestBase,
    Send: (Echo: RemoteEvent, Swap: (Text: unknown) -> unknown, Old: string) -> ()
): ()
    local Echo = Lobby.NeedFixture(Test, "Shared", "Remotes.Echo", "a server that sends back what it gets")
    local Old: string, New: string, Last: string = Test:Random(), Test:Random(), Test:Random()
    local Heard: { unknown }, IsOver: boolean = {}, false

    Test:Connect(Echo.OnClientEvent, function(Text: unknown): ()
        if Text == Last then
            IsOver = true
        elseif Text == Old or Text == New then
            Heard[#Heard + 1] = Text == Old and "the old text" or "the new text"
        end
    end)
    Send(Echo, function(Text: unknown): unknown
        return Text == Old and New or Text
    end, Old)
    Echo:FireServer(Last)

    if not Test:Until(function(): boolean
        return IsOver
    end) then
        Test:Skip("the server of the lobby did not answer in time")
    end

    Test:Same(Heard, { "the new text" }, "what the server got for one call")
end

function Judge.Reaches(Test: Types.TestBase, Counter: string, Action: () -> ()): boolean
    local Before: number = Count(Test, Counter)

    Action()

    return Judge.WaitFor(function(): boolean
        return Count(Test, Counter) > Before
    end)
end

local function RequireInGame(Test: Types.TestBase, Module: ModuleScript): any
    local Game: Witness.Globals, Result: any = Witness.Game(Test), nil

    Witness.Run(Test, function(): ()
        Result = Game.require(Module)
    end)

    return Result
end

function Judge.Sealed(Test: Types.TestBase): { [string]: Function }
    local What: string = "game functions with values that only the server knows"
    local Module: ModuleScript = Lobby.NeedFixture(Test, "Shared", "Modules.Sealed", What)

    Judge.NeedSession(Test)

    return RequireInGame(Test, Module)
end

function Judge.Pages(Test: Types.TestBase): { ModuleScript }
    local Pages: { ModuleScript } = {}

    for Position: number = 1, PageCount do
        local Page: Instance =
            Lobby.NeedFixture(Test, "Gui", `Pages.{Position}`, "modules that differ only in a secret word")

        if Page:IsA("ModuleScript") then
            Pages[Position] = Page
        end
    end

    return Pages
end

function Judge.PageFunctions(Test: Types.TestBase): { Function }
    local Functions: { Function } = {}

    for Position: number, v: ModuleScript in Judge.Pages(Test) do
        Functions[Position] = RequireInGame(Test, v)
    end

    return Functions
end

local function FindWord(Value: unknown, Pattern: string): string?
    for _, v: unknown in next, (type(Value) == "table" and Value or { Value }) do
        local Word: string? = type(v) == "string" and string.match(v, Pattern) or nil

        if Word then
            return Word
        end
    end

    return nil
end

function Judge.CheckPages<T>(Test: Types.TestBase, Pages: { T }, Read: (T) -> unknown): ()
    local Words: { string } = {}

    for Position: number, v: T in Pages do
        local Word: string? = FindWord(Read(v), "Testbed(%u%l+)")

        if not Word then
            Test:Fail(`the result for page {Position}`, "a text that starts with Testbed", "no such text")
        end

        Words[Position] = Word or ""
    end

    Judge.CheckAnswer(Test, "Pages", table.concat(Words, " "), "the ten words of the pages in this order")
end

function Judge.NeedDefault(
    Test: Types.TestBase,
    ModuleName: string,
    ParentName: string,
    Name: string
): (Function, ExecutorTypes.Table)
    local Module: ModuleScript? = GameModules.FindDefault(ModuleName, ParentName)
    local Class: any = Module and RequireInGame(Test, Module)
    local Function: any = Env.Read(Class, Name)

    if type(Function) ~= "function" then
        Test:Unproven(`this game does not have the default Roblox module {ModuleName} with the function {Name}`)
    end

    return Function, Class
end

local function CheckText(
    Test: Types.TestBase,
    Read: (Function) -> unknown,
    Function: Function,
    Text: string,
    Name: string
): ()
    Test:True(FindWord(Read(Function), Text) ~= nil, `the result has the text "{Text}" of the default function {Name}`)
end

function Judge.CheckGameText(Test: Types.TestBase, Read: (Function) -> unknown): ()
    if Lobby.Exists() then
        Judge.CheckPages(Test, Judge.PageFunctions(Test), Read)
        return
    end

    local Function = Judge.NeedDefault(Test, "BaseOcclusion", "CameraModule", "GetOcclusionMode")

    CheckText(Test, Read, Function, "BaseOcclusion Get", "BaseOcclusion:GetOcclusionMode")
end

function Judge.CheckInnerText(Test: Types.TestBase, Read: (Function) -> unknown): ()
    if Lobby.Exists() then
        Judge.CheckPages(Test, Judge.PageFunctions(Test), Read)
        return
    end

    local Function = Judge.NeedDefault(Test, "FlagUtil", "CommonUtils", "getUserFlag")

    CheckText(Test, Read, Function, "IsUserFeatureEnabled", "FlagUtil.getUserFlag")
end

return Judge
