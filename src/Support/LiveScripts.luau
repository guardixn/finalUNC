local GameModules = require("@finalUNC/Support/GameModules")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")

local LiveScripts = {}

local Poses: { string } = { "idle", "walk", "run", "jump", "fall", "climb", "sit", "toolnone" }
local Unusual: boolean = false

local function LobbyScripts(): any
    return {
        Script = Lobby.Find("Scripts", "Waiting"),
        Waits = true,
        Second = function(): any
            return Lobby.Find("Shared", "Scripts.ClientContext")
        end,
        Disabled = function(): any
            return Lobby.Find("Scripts", "Disabled")
        end,
    }
end

function LiveScripts.New(Test: Types.Test): any
    if Lobby.Find("Scripts", "Waiting") then
        return LobbyScripts()
    end

    local Player = game:GetService("Players").LocalPlayer
    local Source: any = Player and Player.Character and Player.Character:FindFirstChild("Animate")
    local Parent = GameModules.PlayerScripts() or Player and Player:FindFirstChildOfClass("PlayerGui")

    if not Source or not Parent or not Source:IsA("LocalScript") or not Source.Enabled then
        Test:Skip("the character has no Animate script, and this check runs a copy of it")
    end

    for _, v: string in Poses do
        if not Source:FindFirstChild(v) then
            Test:Skip("this game replaced the default Animate script, and this check runs a copy of it")
        end
    end

    local Name: string = Test:Random()
    local Folder = Test:Make("Folder", {
        Name = Test:Random(16),
        Parent = Parent,
    })

    local Fixture: any = {
        Waits = false,
        Stopped = false,
    }

    local function Read(Text: any, Kind: any): ()
        if type(Text) ~= "string" or not string.find(Text, Folder.Name, 1, true) then
            return
        end

        Fixture.Waits = Fixture.Waits or Kind == Enum.MessageType.MessageWarning
        Fixture.Stopped = Fixture.Stopped or Kind == Enum.MessageType.MessageError
    end

    function Fixture.ReadHistory(): ()
        local Success: boolean, History: any = pcall(function(): any
            return game:GetService("LogService"):GetLogHistory()
        end)

        for _, v: any in (Success and History or {}) do
            Read(v.message, v.messageType)
        end
    end

    local function Add(Enabled: boolean): any
        local Copy = Source:Clone()

        if not Copy then
            Test:Skip("the Animate script of this game cannot be copied")
        end

        Copy.Name, Copy.Enabled = Name, Enabled
        Copy.Parent = Folder

        for _ = 1, Enabled and 2 or 0 do
            task.wait()
        end

        return Copy
    end

    Test:Connect(game:GetService("LogService").MessageOut, Read)
    Fixture.Script = Add(true)

    function Fixture.Second(): any
        return Add(true)
    end

    function Fixture.Disabled(): any
        return Add(false)
    end

    return Fixture
end

local function HasThread(Test: Types.Test, Script: any): boolean
    local GetThread, GetScript = Test:Find("getscriptthread"), Test:Find("getscriptfromthread")

    if GetThread == Test.Target then
        return false
    end

    local Success: boolean, Thread: any = pcall(GetThread, Script)

    if not Success or type(Thread) ~= "thread" or coroutine.status(Thread) ~= "suspended" then
        return false
    end

    local Found: boolean, Owner: any = pcall(GetScript, Thread)

    return Found and Owner == Script
end

function LiveScripts.Expect(
    Test: Types.Test,
    Fixture: any,
    Condition: () -> (boolean, string),
    What: string,
    Expected: string
): ()
    local Got: string = "nothing"

    local function Check(): boolean
        local Success: boolean, Text: string = Condition()

        Got = Text

        return Success
    end

    if Test:Until(Check, Unusual and 1 or 3) then
        Test:True(true, What)
        return
    end

    Test:Until(function(): boolean
        return Fixture.Waits or Fixture.Stopped
    end, Unusual and 0 or 8)

    if not Fixture.Waits and not Fixture.Stopped then
        Fixture.ReadHistory()
    end

    if Fixture.Waits then
        Test:Fail(What, Expected, `{Got}, although the script is alive and waits`)
    end

    if not Fixture.Stopped and HasThread(Test, Fixture.Script) then
        Test:Fail(
            What,
            Expected,
            `{Got}, although getscriptthread and getscriptfromthread show that the script has a thread that waits`
        )
    end

    Unusual = true

    if Fixture.Stopped then
        Test:Skip("the Animate script of this game is not the default one, so its copy stopped with an error")
    end

    Test:Skip(
        `the function did not find the copy of the Animate script (it gave {Got}), and nothing shows if the copy still runs. If this game has the default Animate script, the function is wrong`
    )
end

local function NeedEnvironment(Test: Types.Test, Fixture: any): any
    local GetEnvironment = Test:Need("getsenv")
    local Space: any = nil

    Test:Until(function(): boolean
        local Success: boolean, Result: any = pcall(GetEnvironment, Fixture.Script)

        Space = Success and Result

        return type(Space) == "table" and rawget(Space, "script") == Fixture.Script
    end, 3)

    if type(Space) ~= "table" or rawget(Space, "script") ~= Fixture.Script then
        Test:Skip("getsenv did not give the environment of the running script, see the result of getsenv")
    end

    return Space
end

function LiveScripts.WithScript(Test: Types.Test, Fixture: any, Script: any, Action: () -> any): any
    local Space = NeedEnvironment(Test, Fixture)

    Space.script = Script

    local Success: boolean, Result: any = pcall(Action)

    Space.script = Fixture.Script

    if not Success then
        Test:Fail(`{Test.TargetName} while the script global is changed`, "no error", `the error {tostring(Result)}`)
    end

    return Result
end

function LiveScripts.NeedThread(Test: Types.Test, Fixture: any, Script: any): any
    local GetThread = Test:Need("getscriptthread")
    local Found: any = nil

    Test:Until(function(): boolean
        local Success: boolean, Result: any = pcall(GetThread, Script)

        Found = Success and Result

        return type(Found) == "thread" and coroutine.status(Found) == "suspended"
    end, 3)

    if type(Found) ~= "thread" or coroutine.status(Found) ~= "suspended" or GetThread(Script) ~= Found then
        Test:Skip("getscriptthread did not give the thread of a running script, see the result of getscriptthread")
    end

    return Found
end

function LiveScripts.RunAs(Test: Types.Test, Action: () -> any): any
    local Space: any = setmetatable({
        script = Test:Make("LocalScript"),
    }, {
        __index = getfenv(),
    })

    local Results: any = nil

    local function Body(): ()
        setfenv(0, Space)
        Results = table.pack(pcall(Action))
    end

    setfenv(Body, Space)
    task.spawn(Body)
    Test:Until(function(): any
        return Results
    end, 3)

    return Results
end

return LiveScripts
