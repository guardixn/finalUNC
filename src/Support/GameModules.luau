local Env: {[string]: any} = Import("Core/Env")
local Identity: {[string]: any} = Import("Support/Identity")
local Values: {[string]: any} = Import("Core/Values")

local GameModules: {[string]: any} = {}

local MostModules: number = 40
local MostFunctions: number = 10
local CoreClasses: {string} = {"Actor", "CoreGui", "CorePackages", "RobloxReplicatedStorage"}

function GameModules.Require(Module: any): any
    return Identity.AsGame(function(): any
        return require(Module)
    end)
end

function GameModules.Need(Test: any, Module: any): any
    local Result: any = GameModules.Require(Module)

    if Result == nil then
        Test:Skip("require does not load a module of the game in this executor. See the result of require")
    end

    return Result
end

function GameModules.PlayerScripts(): any
    local Player: any = game:GetService("Players").LocalPlayer

    return Player and Player:FindFirstChildOfClass("PlayerScripts")
end

function GameModules.PlayerModule(): (any, any)
    for _, v: any in {GameModules.PlayerScripts() or false, game:GetService("StarterPlayer")} do
        local Module: any = v and v:FindFirstChild("PlayerModule")

        if Module and Module:IsA("ModuleScript") then
            return Module, Module:FindFirstChild("PlayerScriptsLoader") or v:FindFirstChild("PlayerScriptsLoader")
        end
    end

    return nil, nil
end

local function FindModule(Root: any, Name: string, ParentName: string): any
    for _, v: any in Root:GetDescendants() do
        if v.Name == Name and v:IsA("ModuleScript") and v.Parent and v.Parent.Name == ParentName then
            return v
        end
    end

    return nil
end

function GameModules.FindDefault(Name: string, ParentName: string): any
    local Starter: any = game:GetService("StarterPlayer")
    local Roots: {any} = {
        GameModules.PlayerScripts() or false,
        Starter:FindFirstChild("PlayerModule") or false,
        Starter:FindFirstChild("StarterPlayerScripts") or false
    }

    for _, Root: any in Roots do
        local Module: any = Root and FindModule(Root, Name, ParentName)

        if Module then
            return Module
        end
    end

    return nil
end

local function IsPublic(Module: any): boolean
    for _, ClassName: string in CoreClasses do
        if Module:FindFirstAncestorOfClass(ClassName) then
            return false
        end
    end

    return Module:IsA("ModuleScript")
end

function GameModules.Loaded(Test: any): {any}
    local First: {any}, Others: {any} = {}, {}
    local NeverLoaded: any = Test:Make("ModuleScript", {
        Parent = game:GetService("SoundService")
    })
    local Success: boolean, Loaded: any = pcall(Test:Find("getloadedmodules"))

    if not Success or type(Loaded) ~= "table" or Values.Has(Loaded, NeverLoaded) then
        return First
    end

    for _, v: any in Loaded do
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

local function IsGameScript(Object: any): boolean
    return (Object:IsA("LocalScript") or Object:IsA("Script"))
        and Object:IsDescendantOf(game)
        and not Object:FindFirstAncestorOfClass("Actor")
end

function GameModules.RunningScripts(): {any}?
    local Success: boolean, List: any = pcall((Env.Find("getrunningscripts")))
    local Found: {any} = {}

    if not Success or type(List) ~= "table" then
        return nil
    end

    for _, v: any in next, List do
        local IsReadable: boolean, IsUsable: boolean = pcall(IsGameScript, v)

        if IsReadable and IsUsable then
            table.insert(Found, v)
        end
    end

    return Found
end

function GameModules.Functions(Value: any): {any}
    local Found: {any}, Current: any = {}, Value

    for _ = 1, 3 do
        for _, v: any in next, (type(Current) == "table" and Current or {Current}) do
            if #Found < MostFunctions and type(v) == "function" and debug.info(v, "s") ~= "[C]" then
                table.insert(Found, v)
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