local Env = require("@finalUNC/Shared/Env")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

local GameModules = {}

local MostModules: number = 40
local MostFunctions: number = 10
local CoreClasses: { string } = { "Actor", "CoreGui", "CorePackages", "RobloxReplicatedStorage" }

function GameModules.Require(Module: ModuleScript): any
    local Require: (ModuleScript) -> any = require

    return Identity.AsGame(function(): any
        return Require(Module)
    end)
end

function GameModules.Need(Test: Types.TestBase, Module: ModuleScript): any
    local Result = GameModules.Require(Module)

    if Result == nil then
        Test:Skip("require does not load a module of the game in this executor. See the result of require")
    end

    return Result
end

function GameModules.PlayerScripts(): PlayerScripts?
    local Player: Player? = game:GetService("Players").LocalPlayer

    return Player and Player:FindFirstChildOfClass("PlayerScripts")
end

local function FindPlayerModule(Root: Instance?): (ModuleScript?, Instance?)
    local Module: Instance? = Root and Root:FindFirstChild("PlayerModule")

    if Root and Module and Module:IsA("ModuleScript") then
        return Module, Module:FindFirstChild("PlayerScriptsLoader") or Root:FindFirstChild("PlayerScriptsLoader")
    end

    return nil, nil
end

function GameModules.PlayerModule(): (ModuleScript?, Instance?)
    local Module: ModuleScript?, Loader: Instance? = FindPlayerModule(GameModules.PlayerScripts())

    if Module then
        return Module, Loader
    end

    return FindPlayerModule(game:GetService("StarterPlayer"))
end

local function FindModule(Root: Instance?, Name: string, ParentName: string): ModuleScript?
    for _, v: Instance in Root and Root:GetDescendants() or {} do
        if v.Name == Name and v:IsA("ModuleScript") and v.Parent and v.Parent.Name == ParentName then
            return v
        end
    end

    return nil
end

function GameModules.FindDefault(Name: string, ParentName: string): ModuleScript?
    local Starter: StarterPlayer = game:GetService("StarterPlayer")

    return FindModule(GameModules.PlayerScripts(), Name, ParentName)
        or FindModule(Starter:FindFirstChild("PlayerModule"), Name, ParentName)
        or FindModule(Starter:FindFirstChild("StarterPlayerScripts"), Name, ParentName)
end

local function IsPublic(Module: Instance): boolean
    for _, ClassName: string in CoreClasses do
        if Module:FindFirstAncestorOfClass(ClassName) then
            return false
        end
    end

    return Module:IsA("ModuleScript")
end

function GameModules.Loaded(Test: Types.TestBase): { ModuleScript }
    local First: { ModuleScript }, Others: { ModuleScript } = {}, {}
    local NeverLoaded: ModuleScript = Test:Make("ModuleScript", {
        Parent = game:GetService("SoundService"),
    })
    local Success: boolean, Loaded: any = pcall((Env.Find("getloadedmodules")))

    if not Success or type(Loaded) ~= "table" or Values.Has(Loaded, NeverLoaded) then
        return First
    end

    for _, v: ModuleScript in Loaded do
        local IsReadable: boolean, IsUsable: boolean = pcall(IsPublic, v)

        if not IsReadable or not IsUsable then
            continue
        end

        if v.Name == "PlayerModule" or v:FindFirstAncestor("PlayerModule") then
            table.insert(First, v)
        elseif #Others < MostModules then
            table.insert(Others, v)
        end
    end

    return table.move(Others, 1, #Others, #First + 1, First)
end

local function IsGameScript(Object: Instance): boolean
    return (Object:IsA("LocalScript") or Object:IsA("Script"))
        and Object:IsDescendantOf(game)
        and not Object:FindFirstAncestorOfClass("Actor")
end

function GameModules.RunningScripts(): { LuaSourceContainer }?
    local Success: boolean, List: any = pcall((Env.Find("getrunningscripts")))
    local Found: { LuaSourceContainer } = {}

    if not Success or type(List) ~= "table" then
        return nil
    end

    for _, v: LuaSourceContainer in next, List do
        local IsReadable: boolean, IsUsable: boolean = pcall(IsGameScript, v)

        if IsReadable and IsUsable then
            table.insert(Found, v)
        end
    end

    return Found
end

function GameModules.Functions(Value: any): { (...any) -> ...any }
    local Found: { (...any) -> ...any }, Current: any = {}, Value

    for _ = 1, 3 do
        for _, v: any in next, (type(Current) == "table" and Current or { Current }) do
            local Function: ((...any) -> ...any)? = type(v) == "function" and v or nil

            if Function and #Found < MostFunctions and debug.info(Function, "s") ~= "[C]" then
                table.insert(Found, Function)
            end
        end

        if type(Current) ~= "table" then
            break
        end

        Current = getmetatable(Current)
    end

    return Found
end

return GameModules
