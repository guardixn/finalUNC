local GameModules = require("@finalUNC/Support/GameModules")
local Judge = require("@finalUNC/Support/Judge")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Witness")

local Scripts = {}

local Config: { [string]: any } = {
    FireplaceTemperature = 640,
    SnowflakeCount = 1200,
    LanternDistance = 12.5,
    GreetingText = "warm and dry",
    IsDoorLocked = true,
    MarshmallowSettings = {
        ToastingSeconds = 45,
        SecretFlavor = "cinnamon",
    },
}

local Plain: { { string } } = {
    { "VehicleCameraConfig", "VehicleCamera" },
    { "ConnectionUtil", "CommonUtils" },
    { "BaseOcclusion", "CameraModule" },
    { "AtomicBinding", "RbxCharacterSounds" },
}

local NeedParent: { { string } } = {
    { "Keyboard", "ControlModule" },
    { "Poppercam", "CameraModule" },
}

local PrivateText: string = "BaseOcclusion Get"

local function IsSource(Object: any): (boolean, string)
    return Object:IsA("LuaSourceContainer"), Object.ClassName
end

function Scripts.Module(Name: string): any
    return Lobby.Find("Shared", `Modules.{Name}`)
end

function Scripts.Modules(): { any }
    if Scripts.Module("Config") and Scripts.Module("TwinOne") then
        return { Scripts.Module("Config"), Scripts.Module("TwinOne") }
    end

    local Found: { any } = {}

    for _, Names: { string } in Plain do
        table.insert(Found, GameModules.FindDefault(table.unpack(Names)))
    end

    return Found
end

local function CopyOf(Test: Types.Test, Source: any): any
    local Copy: any = Source and Source:Clone()

    if not Copy then
        Test:Skip("this game does not have the default Roblox modules that this check copies")
    end

    Test:Type(Copy, "Instance", "the clone of a module of the game")
    Test:Defer(function()
        Copy:Destroy()
    end)
    Copy:ClearAllChildren()
    Copy.Name = Test:Random()

    return Copy
end

function Scripts.Fresh(Test: Types.Test, Position: number?): any
    return CopyOf(Test, Scripts.Modules()[Position or 1])
end

function Scripts.Client(Test: Types.Test): any
    local Waiting = Lobby.Find("Scripts", "Waiting")
    local Player = game:GetService("Players").LocalPlayer

    if Waiting then
        return Waiting
    end

    for _, v: any in { Player and Player.Character or false, GameModules.PlayerScripts() or false } do
        for _, Name: string in { "Animate", "RbxCharacterSounds", "PlayerScriptsLoader" } do
            local Script: any = v and v:FindFirstChild(Name)

            if Script and Script:IsA("LocalScript") then
                return Script
            end
        end
    end

    return Test:Skip("this game does not have the default Roblox LocalScripts that this check reads")
end

function Scripts.LoadInGame(Test: Types.Test, Module: any): boolean
    local Require = Witness.Game(Test).require

    return Witness.Run(Test, function(): boolean
        return (pcall(Require, Module))
    end)
end

function Scripts.FailInGame(Test: Types.Test): any
    for _, Names: { string } in NeedParent do
        local Source = GameModules.FindDefault(table.unpack(Names))
        local Copy: any = Source and CopyOf(Test, Source)

        if Copy and not Scripts.LoadInGame(Test, Copy) then
            return Copy
        end
    end

    return Test:Skip("this game has no default Roblox module that raises an error when it has no parent")
end

function Scripts.Functions(Value: any): { any }
    local Found: { any } = {}

    for _, v: any in next, (type(Value) == "table" and Value or { Value }) do
        if type(v) == "function" then
            table.insert(Found, v)
        end
    end

    return Found
end

local function CheckPrivateText(Test: Types.Test, Read: (any) -> string): ()
    local Source = GameModules.FindDefault("BaseOcclusion", "CameraModule")

    if not Source then
        Test:Unproven("this game has no module with a text that only its code shows")
    end

    local Text: string = Read(CopyOf(Test, Source))
    local HasText: boolean = string.find(Text, PrivateText, 1, true) ~= nil

    Test:True(HasText, `the result shows the text "{PrivateText}" from a function of the default module BaseOcclusion`)
end

function Scripts.CheckCode(Test: Types.Test, Read: (any) -> string): ()
    if Lobby.Exists() then
        Judge.CheckPages(Test, Judge.Pages(Test), Read)
    else
        CheckPrivateText(Test, Read)
    end
end

function Scripts.Data(Test: Types.Test): (any, any)
    local Source = Scripts.Modules()[1]
    local Module = Scripts.Fresh(Test)

    if Source == Scripts.Module("Config") then
        return Module, Config
    end

    if Source.Name ~= "VehicleCameraConfig" then
        Test:Skip("this game does not have the module VehicleCameraConfig, which is a table without functions")
    end

    return Module, GameModules.Need(Test, Module)
end

function Scripts.Twins(Test: Types.Test): (any, any, any)
    local One = Scripts.Module("TwinOne")
    local Two = Scripts.Module("TwinTwo")
    local Changed = Scripts.Module("TwinChanged")

    if not One or not Two or not Changed then
        Test:Unproven("only the finalUNC lobby has two equal modules and one that differs in one number")
    end

    return One, Two, Changed
end

function Scripts.Words(Value: any): { string }
    local Words: { string } = {}

    for Key: string, v: any in Value do
        table.insert(Words, Key)

        if type(v) == "table" then
            local Inner: { string } = Scripts.Words(v)

            table.move(Inner, 1, #Inner, #Words + 1, Words)
        elseif type(v) == "string" then
            table.insert(Words, v)
        end
    end

    return Words
end

function Scripts.Owns(Script: any): boolean
    local Caller = Lobby.Find("Scripts", "Caller")

    if Caller then
        return Script == Caller
    end

    local Module, Loader = GameModules.PlayerModule()

    if typeof(Script) ~= "Instance" or not Module then
        return false
    end

    return Script == Module or Script == Loader or Script:IsDescendantOf(Module)
end

function Scripts.HideScript(Test: Types.Test): (() -> ())?
    local Hidden: { any }, Level: number = {}, 0
    local Environments: { any } = { getfenv(0) }

    repeat
        Level += 1

        local Function = debug.info(Level, "f")

        if Function and debug.info(Function, "s") ~= "[C]" then
            table.insert(Environments, getfenv(Function))
        end
    until not Function

    for _, v: any in Environments do
        local Script: any = rawget(v, "script")

        if Scripts.Owns(Script) then
            table.insert(Hidden, {
                Environment = v,
                Script = Script,
            })
            rawset(v, "script", nil)
        end
    end

    local function Show(): ()
        for _, v: any in Hidden do
            rawset(v.Environment, "script", v.Script)
        end

        table.clear(Hidden)
    end

    Test:Defer(Show)

    return #Hidden > 0 and Show or nil
end

function Scripts.NeedGameCall(Test: Types.Test): ()
    Witness.Run(Test, function() end)
end

local function IsHidden(Module: any): boolean
    return Module.Name == "TestbedCopy" and Module.Parent == nil
end

function Scripts.CheckHiddenModule(Test: Types.Test, List: any): ()
    local Hidden: any = nil

    Judge.NeedSession(Test)

    for _, v: any in next, List do
        local Success: boolean, Result: any = pcall(IsHidden, v)

        Hidden = Success and Result and v or Hidden
    end

    Test:Differs(Hidden, nil, "the entry for the module TestbedCopy, which has no parent")

    local Value = GameModules.Need(Test, Hidden)

    Judge.CheckAnswer(
        Test,
        "Module",
        type(Value) == "table" and rawget(Value, "Secret"),
        "the text that this module holds"
    )
end

local function IsAnyLoaded(Root: any, IsLoaded: (any) -> boolean): boolean
    for _, v: any in Root:GetDescendants() do
        if v:IsA("ModuleScript") and v.Name ~= "ControlModule" and IsLoaded(v) then
            return true
        end
    end

    return Root:IsA("ModuleScript") and IsLoaded(Root)
end

function Scripts.LoadedByGame(Test: Types.Test, IsLoaded: (any) -> boolean): boolean
    if Scripts.Module("Loaded") and Scripts.Module("Nested.Inner") then
        return IsLoaded(Scripts.Module("Loaded")) and IsLoaded(Scripts.Module("Nested.Inner"))
    end

    local Module, Loader = GameModules.PlayerModule()
    local Folder = GameModules.PlayerScripts()
    local Sounds: any = Folder and Folder:FindFirstChild("RbxCharacterSounds")
    local IsDefault: boolean = Sounds and Sounds:IsA("BaseScript") and Sounds:FindFirstChild("AtomicBinding") ~= nil

    if not IsDefault or not Sounds.Enabled or not Loader or not Loader:IsA("BaseScript") or not Loader.Enabled then
        Test:Skip("this game does not have the default player scripts")
    end

    return Test:Until(function(): boolean
        return IsAnyLoaded(Module, IsLoaded) or IsAnyLoaded(Sounds, IsLoaded)
    end)
end

function Scripts.Survey(Test: Types.Test, List: any, What: string): any
    Test:Type(List, "table", What)

    local Result: any = {
        Set = {},
        Count = 0,
    }

    for _, v: any in next, List do
        local Success: boolean, Accepted: any, ClassName: any = pcall(IsSource, v)

        Result.Count += 1

        if Result.Set[v] then
            Result.Repeated = Result.Repeated or v
        end

        if typeof(v) ~= "Instance" or Success and not Accepted then
            Result.Strange = Result.Strange or v
        end

        if Success and ClassName == "CoreScript" then
            Result.Core = Result.Core or v
        end

        if Success and ClassName ~= "ModuleScript" then
            Result.Other = Result.Other or v
        end

        Result.Set[v] = true
    end

    return Result
end

function Scripts.NeedModule(Test: Types.Test): ()
    if not Scripts.Modules()[1] then
        Test:Skip("the result is correct, but this game has no default Roblox module to prove that the function works")
    end
end

function Scripts.GivesNone(Test: Types.Test, What: string, ...: any): ()
    Test:GivesNone(What, Test.Target, ...)
    Scripts.NeedModule(Test)
end

function Scripts.Compare(Test: Types.Test, Got: any, Want: any, What: string): ()
    Test:Type(Got, "table", What)

    for Key: any, Value: any in next, Want do
        local Kind: string = type(Value)

        Test:Type(rawget(Got, Key), typeof(Value), `the field {tostring(Key)} of {What}`)

        if Kind == "number" or Kind == "string" or Kind == "boolean" then
            Test:Equal(rawget(Got, Key), Value, `the field {tostring(Key)} of {What}`)
        end
    end

    for Key: any in next, Got do
        Test:Differs(rawget(Want, Key), nil, `the field {tostring(Key)} of the original value`)
    end
end

return Scripts
