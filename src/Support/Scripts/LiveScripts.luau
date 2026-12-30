local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")

type Table = ExecutorTypes.Table
type OwnedScript = LocalScript | Script

export type Fixture = {
    Script: OwnedScript,
    Waits: boolean,
    Stopped: boolean,
    GetSecond: () -> OwnedScript,
    GetDisabled: () -> OwnedScript,
    ReadHistory: () -> (),
}

local LiveScripts = {}

local Poses: { string } = { "idle", "walk", "run", "jump", "fall", "climb", "sit", "toolnone" }
local HasUnusualAnimate: boolean = false
local TimeBetween: number, MostTries: number = 0.15, 5

local function LobbyFixture(Test: Types.TestBase): Fixture
    return {
        Script = Lobby.NeedFixture(Test, "Scripts", "Waiting", "a script that waits"),
        Waits = true,
        Stopped = false,
        GetSecond = function(): OwnedScript
            return Lobby.NeedFixture(Test, "Shared", "Scripts.ClientContext", "a Script that runs on the client")
        end,
        GetDisabled = function(): OwnedScript
            return Lobby.NeedFixture(Test, "Scripts", "Disabled", "a disabled script")
        end,
        ReadHistory = function(): () end,
    }
end

local function NeedAnimate(Test: Types.TestBase): LocalScript
    local Player: Player? = game:GetService("Players").LocalPlayer
    local Source: Instance? = Player and Player.Character and Player.Character:FindFirstChild("Animate")

    if not Source or not Source:IsA("LocalScript") or not Source.Enabled then
        return Test:Skip("the character has no Animate script, and this check runs a copy of it")
    end

    for _, v: string in Poses do
        if not Source:FindFirstChild(v) then
            Test:Skip("this game replaced the default Animate script, and this check runs a copy of it")
        end
    end

    return Source
end

local function NeedContainer(Test: Types.TestBase): Instance
    local Player: Player? = game:GetService("Players").LocalPlayer

    return GameModules.PlayerScripts()
        or Player and Player:FindFirstChildOfClass("PlayerGui")
        or Test:Skip("this game has no PlayerScripts and no PlayerGui, so a script cannot run there")
end

function LiveScripts.NewCopy(Test: Types.TestBase): Fixture
    local Source: LocalScript, Name: string = NeedAnimate(Test), Test:Random()
    local LogService: LogService = game:GetService("LogService")
    local Folder = Test:Make("Folder", {
        Name = Test:Random(16),
        Parent = NeedContainer(Test),
    })

    local function Add(IsEnabled: boolean): LocalScript
        local Copy = Source:Clone() or Test:Skip("the Animate script of this game cannot be copied")

        Copy.Name, Copy.Enabled = Name, IsEnabled
        Copy.Parent = Folder

        for _ = 1, IsEnabled and 2 or 0 do
            task.wait()
        end

        return Copy
    end

    local Fixture: Fixture = {
        Script = Source,
        Waits = false,
        Stopped = false,
        GetSecond = function(): OwnedScript
            return Add(true)
        end,
        GetDisabled = function(): OwnedScript
            return Add(false)
        end,
        ReadHistory = function(): () end,
    }

    local function Read(Text: string, Kind: Enum.MessageType): ()
        if string.find(Text, Folder.Name, 1, true) then
            Fixture.Waits = Fixture.Waits or Kind == Enum.MessageType.MessageWarning
            Fixture.Stopped = Fixture.Stopped or Kind == Enum.MessageType.MessageError
        end
    end

    function Fixture.ReadHistory(): ()
        pcall(function(): ()
            for _, v in LogService:GetLogHistory() do
                Read(v.message, v.messageType)
            end
        end)
    end

    Test:Connect(LogService.MessageOut, Read)
    Fixture.Script = Add(true)

    return Fixture
end

function LiveScripts.New(Test: Types.TestBase): Fixture
    if Lobby.Find("Scripts", "Waiting") then
        return LobbyFixture(Test)
    end

    return LiveScripts.NewCopy(Test)
end

function LiveScripts.CheckHidden(Test: Types.TestBase, Finds: (Script: OwnedScript) -> boolean, What: string): ()
    local Script: OwnedScript = LiveScripts.NewCopy(Test).Script

    local function Try(): boolean
        for _ = 1, MostTries do
            if Finds(Script) then
                return true
            end

            task.wait(TimeBetween)
        end

        return false
    end

    if not Try() then
        Test:Skip("the function does not find this script while it has a parent either, see its other checks")
    end

    Test:Defer(function(): ()
        Script:Destroy()
    end)
    Script.Parent = nil
    Test:True(Try(), What)
end

local function OwnsThread(Test: Types.Test, Script: OwnedScript): boolean
    local GetThread, GetScript = Test:Find("getscriptthread"), Test:Find("getscriptfromthread")

    if not GetThread or not GetScript or GetThread == Test.Target then
        return false
    end

    local Success: boolean, Result: boolean = pcall(function(): boolean
        local Thread: thread? = GetThread(Script)

        return Thread ~= nil and coroutine.status(Thread) == "suspended" and GetScript(Thread) == Script
    end)

    return Success and Result
end

function LiveScripts.Expect(
    Test: Types.Test,
    Fixture: Fixture,
    Condition: () -> (boolean, string),
    What: string,
    Expected: string
): ()
    local Got: string, Asked: number = "nothing", 0

    local function Check(): boolean
        if os.clock() - Asked < TimeBetween then
            return false
        end

        Asked = os.clock()

        local Success: boolean, Text: string = Condition()

        Got = Text

        return Success
    end

    if Test:Until(Check, HasUnusualAnimate and 1 or 3) then
        Test:True(true, What)
        return
    end

    Test:Until(function(): boolean
        return Fixture.Waits or Fixture.Stopped
    end, HasUnusualAnimate and 0 or 8)

    if not Fixture.Waits and not Fixture.Stopped then
        Fixture.ReadHistory()
    end

    if Fixture.Waits then
        Test:Fail(What, Expected, `{Got}, although the script is alive and waits`)
    end

    if not Fixture.Stopped and OwnsThread(Test, Fixture.Script) then
        Test:Fail(
            What,
            Expected,
            `{Got}, although getscriptthread and getscriptfromthread show that the script has a thread that waits`
        )
    end

    HasUnusualAnimate = true

    if Fixture.Stopped then
        Test:Skip("the Animate script of this game is not the default one, so its copy stopped with an error")
    end

    Test:Skip(
        `the function did not find the copy of the Animate script (it gave {Got}), and nothing shows if the copy still runs. If this game has the default Animate script, the function is wrong`
    )
end

local function NeedEnvironment(Test: Types.TestBase, Script: OwnedScript): Table
    local GetEnvironment, Space: Table? = Test:Need("getsenv"), nil

    Test:Until(function(): boolean
        local Success: boolean, Result: any = pcall(GetEnvironment, Script)

        Space = Success and type(Result) == "table" and rawget(Result, "script") == Script and Result or nil

        return Space ~= nil
    end, 3)

    return Space or Test:Skip("getsenv did not give the environment of the running script, see the result of getsenv")
end

function LiveScripts.WithScript<T>(Test: Types.TestBase, Fixture: Fixture, Script: LocalScript?, Action: () -> T): T
    local Space: Table = NeedEnvironment(Test, Fixture.Script)

    Space.script = Script

    local Success: boolean, Result: any = pcall(Action)

    Space.script = Fixture.Script

    if not Success then
        Test:Fail(`{Test.TargetName} while the script global is changed`, "no error", `the error {tostring(Result)}`)
    end

    return Result
end

function LiveScripts.NeedThread(Test: Types.TestBase, Script: OwnedScript): thread
    local GetThread, Found: thread? = Test:Need("getscriptthread"), nil

    Test:Until(function(): boolean
        local Success: boolean, Result: any = pcall(GetThread, Script)

        Found = Success and type(Result) == "thread" and coroutine.status(Result) == "suspended" and Result or nil

        return Found ~= nil
    end, 3)

    if not Found or GetThread(Script) ~= Found then
        return Test:Skip(
            "getscriptthread did not give the thread of a running script, see the result of getscriptthread"
        )
    end

    return Found
end

function LiveScripts.CallWithFalseScript(Test: Types.TestBase, Action: () -> unknown): unknown
    local Results: Table?, Space: Table =
        nil, setmetatable({
            script = Test:Make("LocalScript"),
        }, {
            __index = getfenv(),
        })

    local function Body(): ()
        setfenv(0, Space)
        Results = table.pack(pcall(Action))
    end

    setfenv(Body, Space)
    task.spawn(Body)
    Test:Until(function(): boolean
        return Results ~= nil
    end, 3)

    local Result = Test:Type(Results, "table", "the results of the call in a thread with a false script global")

    Test:True(Result[1], "the call in a thread with a false script global returned without an error")

    return Result[2]
end

return LiveScripts
