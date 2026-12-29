local GameModules = require("@finalUNC/Support/GameModules")
local Judge = require("@finalUNC/Support/Judge")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")
local Witness = require("@finalUNC/Support/Witness")

local Environment = {}

function Environment.Finds(
    Test: Types.Test,
    Kind: string,
    Options: { [string]: any },
    Value: any,
    Tries: number?
): boolean
    for Try = 1, Tries or 3 do
        if Try > 1 then
            task.wait()
        end

        local List = Test:Runs(`{Test.TargetName} with valid options`, Test.Target, Kind, Options)

        Test:Type(List, "table", "the result without ReturnOne")

        if Values.Has(List, Value) then
            return true
        end
    end

    return false
end

function Environment.CheckName(Test: Types.Test, Probe: (...any) -> ...any): string
    local Name: string? = debug.info(Probe, "n")

    if not Name or Name == "" then
        Test:Skip("this executor loads scripts without function names, so a search by name cannot work")
    end

    return Name or ""
end

function Environment.Trap(): (any, () -> number)
    local Calls: number = 0

    local function Count(): nil
        Calls += 1

        return nil
    end

    return {
        __index = Count,
        __newindex = Count,
        __len = Count,
        __eq = Count,
        __iter = Count,
        __call = Count,
        __tostring = Count,
    }, function(): number
        return Calls
    end
end

local function FindAnimate(): any
    local LocalPlayer = game:GetService("Players").LocalPlayer
    local Character: any = LocalPlayer and LocalPlayer.Character
    local Animate: any = Character and Character:FindFirstChild("Animate")

    if not Animate or not Animate:IsA("LocalScript") or not Animate.Enabled then
        return nil
    end

    if not Animate:IsDescendantOf(workspace) or Animate:FindFirstAncestorOfClass("Actor") then
        return nil
    end

    if not Animate:FindFirstChild("idle") or not Animate:FindFirstChild("walk") then
        return nil
    end

    local Running: { any }? = GameModules.RunningScripts()

    return (not Running or Values.Has(Running, Animate)) and Animate or nil
end

function Environment.LocalScripts(InActor: boolean): { any }
    local LocalPlayer = game:GetService("Players").LocalPlayer
    local List: { any } = {}

    if not LocalPlayer then
        return List
    end

    if InActor then
        table.insert(List, Lobby.Find("Scripts", "Actors.Parallel.Worker"))
    end

    for _, Name: string in { "PlayerScripts", "PlayerGui" } do
        local Container = LocalPlayer:FindFirstChildOfClass(Name)

        for _, v: Instance in (Container and Container:GetDescendants() or {}) do
            local IsInActor: boolean = v:FindFirstAncestorOfClass("Actor") ~= nil

            if #List < 50 and v:IsA("LocalScript") and v.Enabled and IsInActor == InActor then
                table.insert(List, v)
            end
        end
    end

    return List
end

function Environment.KnownScript(): any
    return Lobby.Find("Scripts", "Waiting") or FindAnimate()
end

local function ListScripts(): { any }
    local Known = Environment.KnownScript()

    return Known and { Known } or Environment.LocalScripts(false)
end

function Environment.Running(GetEnvironment: (any) -> any): (any, any)
    for _, v: any in ListScripts() do
        local Success: boolean, Result: any = pcall(GetEnvironment, v)

        if Success and type(Result) == "table" then
            return v, Result
        end
    end

    return nil, nil
end

local function LobbyModules(): { any }
    local Modules: { any } = {}

    for _, v: string in { "Loaded", "Action", "Nested.Inner" } do
        table.insert(Modules, Lobby.Find("Shared", `Modules.{v}`))
    end

    return Modules
end

local function ListModules(Test: Types.Test): { any }
    if Lobby.Exists() then
        return LobbyModules()
    end

    local Loaded: { any }, PlayerModule, Loader = GameModules.Loaded(Test), GameModules.PlayerModule()

    if #Loaded > 0 or not Loader then
        return Loaded
    end

    return { PlayerModule, PlayerModule:FindFirstChild("CameraModule"), PlayerModule:FindFirstChild("ControlModule") }
end

local function FunctionOf(Game: any, Module: any): any
    for _, v: any in GameModules.Functions(GameModules.Require(Module)) do
        if rawget(Game.getfenv(v), "script") == Module then
            return v
        end
    end

    return nil
end

local function FindModules(Test: Types.Test, Count: number): { { Module: any, Function: any } }
    local Game, Found: { { Module: any, Function: any } } = Witness.Game(Test), {}

    for _, v: any in ListModules(Test) do
        local Function = FunctionOf(Game, v)

        if Function then
            table.insert(Found, {
                Module = v,
                Function = Function,
            })
        end

        if #Found == Count then
            break
        end
    end

    return Found
end

function Environment.Modules(Test: Types.Test, Count: number): { { Module: any, Function: any } }
    local Found: { { Module: any, Function: any } } = FindModules(Test, Count)

    if #Found < Count then
        Test:Skip(`the check found {#Found} of the {Count} loaded ModuleScripts with a Luau function that it needs`)
    end

    return Found
end

function Environment.FindsGameFunction(Test: Types.Test, Search: ({ [string]: any }) -> any): ()
    if not Lobby.Exists() then
        local Function = Environment.Modules(Test, 1)[1].Function
        local List = Search({
            Name = Environment.CheckName(Test, Function),
        })

        Test:Contains(List, Function, "the result, for a function of a game module")
        return
    end

    local Info, Texts: { string } = Witness.Game(Test).debug.info, {}
    local List = Search({
        Name = "TestbedKeeper",
    })

    for _, v: any in next, Test:Type(List, "table", "the result") do
        if type(v) == "function" and Info(v, "n") == "TestbedKeeper" then
            local _, Result: any = pcall(v)

            table.insert(Texts, type(Result) == "string" and Result or nil)
        end
    end

    Test:True(Judge.HasAnswer(Test, "Function", Texts), "the server knows the text of the found function TestbedKeeper")
end

function Environment.FindsGameTable(Test: Types.Test, Search: ({ [string]: any }) -> any): ()
    if not Lobby.Exists() then
        local Value: string = Values.RandomName()
        local Object = Witness.Game(Test).table.pack(Value)
        local List = Search({
            Values = { Value },
        })

        Test:Contains(List, Object, "the result, for a table that a function of the game made")
        Test:Equal(Object[1], Value, "the value in the table")
        return
    end

    local Texts: { string } = {}
    local List = Search({
        Keys = { "TestbedTable" },
    })

    for _, v: any in next, Test:Type(List, "table", "the result") do
        local Value = type(v) == "table" and rawget(v, "TestbedTable")

        table.insert(Texts, type(Value) == "string" and Value or nil)
    end

    Test:True(
        Judge.HasAnswer(Test, "Table", Texts),
        "the server knows the text of the found table, at the key TestbedTable"
    )
end

local function CheckOwnGlobal(Test: Types.Test): ()
    local Module = Lobby.Find("Shared", "Modules.Loaded")

    if not Module then
        return
    end

    local Result = Test:Type(Test.Target(Module), "table", "the environment of the module Loaded")

    Test:Equal(rawget(Result, "TestbedModule"), "loaded", "the global TestbedModule, which the code of the module set")
end

function Environment.CheckModule(Test: Types.Test): ()
    CheckOwnGlobal(Test)

    local Loaded = Environment.Modules(Test, 1)[1]
    local Result = Test:Type(Test.Target(Loaded.Module), "table", "the environment of a loaded ModuleScript")

    Test:Equal(Result.script, Loaded.Module, "the script global in the result")
    Test:Equal(Result, Witness.Game(Test).getfenv(Loaded.Function), "the environment of a function of the module")
end

function Environment.CheckRawSearch(Test: Types.Test): ()
    local Meta, Calls: () -> number = Environment.Trap()
    local Trap: any = setmetatable({}, Meta)
    local Probe: any = setfenv(function() end, Trap)

    pcall(Test.Target, Test:Make("ModuleScript"))
    Test:Equal(Calls(), 0, "the number of metamethod calls")
    Test:True(rawequal(getfenv(Probe), Trap), "the function of the check still has its environment")
    Environment.NeedAnswer(Test)
end

function Environment.NeedAnswer(Test: Types.Test): ()
    if Environment.Running(Test.Target) then
        return
    end

    for _, v: any in FindModules(Test, 1) do
        local Success: boolean, Result: any = pcall(Test.Target, v.Module)

        if Success and type(Result) == "table" then
            return
        end
    end

    Test:Skip(
        `{Test.TargetName} gave no environment for any script of this game, so a call without a result proves nothing`
    )
end

return Environment
