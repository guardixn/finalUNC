local Compile = require("@finalUNC/Support/Closures/Compile")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Scripts = require("@finalUNC/Support/Scripts/Scripts")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Function = ExecutorTypes.Function
type Table = ExecutorTypes.Table
type Options = { [string]: any }

export type LoadedModule = {
    Module: ModuleScript,
    Function: Function,
}

local Environment = {}

local MostScripts: number = 50

function Environment.Finds(
    Test: Types.Test,
    Kind: "function" | "table",
    Options: Options,
    Value: unknown,
    Tries: number?
): boolean
    for Try = 1, Tries or 3 do
        if Try > 1 then
            task.wait()
        end

        local List = Test:Runs(`{Test.TargetName} with valid options`, Test.Target, Kind, Options)

        if Values.Has(Test:Type(List, "table", "the result without ReturnOne"), Value) then
            return true
        end
    end

    return false
end

function Environment.CheckName(Test: Types.TestBase, Probe: Function): string
    local Name: string? = debug.info(Probe, "n")

    if not Name or Name == "" then
        Test:Skip("this executor loads scripts without function names, so a search by name cannot work")
    end

    return Name or ""
end

function Environment.NewOuter(Test: Types.TestBase): (string, () -> Function)
    local Name: string, OuterName: string = Values.RandomName(), Values.RandomName()
    local Inner: string = `local Value = \{\}\nlocal function {Name}()\nreturn Value\nend\nreturn {Name}`
    local Outer: any = Compile.Need(Test, `local function {OuterName}()\n{Inner}\nend\nreturn {OuterName}`)()

    Environment.CheckName(Test, Outer)

    return Name, Outer
end

function Environment.Trap(): (Table, () -> number)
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

local function IsUsualAnimate(Script: LocalScript): boolean
    return Script.Enabled
        and Script:IsDescendantOf(workspace)
        and not Script:FindFirstAncestorOfClass("Actor")
        and Script:FindFirstChild("idle") ~= nil
        and Script:FindFirstChild("walk") ~= nil
end

local function FindAnimate(): LocalScript?
    local Player: Player? = game:GetService("Players").LocalPlayer
    local Animate: Instance? = Player and Player.Character and Player.Character:FindFirstChild("Animate")

    if not Animate or not Animate:IsA("LocalScript") or not IsUsualAnimate(Animate) then
        return nil
    end

    local Running = GameModules.RunningScripts()

    return (not Running or table.find(Running, Animate)) and Animate or nil
end

local function AddLocalScripts(List: { LocalScript }, Container: Instance?, InActor: boolean): ()
    for _, v: Instance in Container and Container:GetDescendants() or {} do
        local IsInActor: boolean = v:FindFirstAncestorOfClass("Actor") ~= nil

        if #List < MostScripts and v:IsA("LocalScript") and v.Enabled and IsInActor == InActor then
            table.insert(List, v)
        end
    end
end

function Environment.LocalScripts(InActor: boolean): { LocalScript }
    local Player: Player? = game:GetService("Players").LocalPlayer
    local Worker: LocalScript? = Lobby.Find("Scripts", "Actors.Parallel.Worker")
    local List: { LocalScript } = {}

    if InActor and Worker then
        table.insert(List, Worker)
    end

    AddLocalScripts(List, GameModules.PlayerScripts(), InActor)
    AddLocalScripts(List, Player and Player:FindFirstChildOfClass("PlayerGui"), InActor)

    return List
end

function Environment.KnownScript(): LocalScript?
    return Lobby.Find("Scripts", "Waiting") or FindAnimate()
end

function Environment.Running(GetEnvironment: Function): (LocalScript?, Table?)
    local Known = Environment.KnownScript()

    for _, v: LocalScript in Known and { Known } or Environment.LocalScripts(false) do
        local Success: boolean, Result: any = pcall(GetEnvironment, v)

        if Success and type(Result) == "table" then
            return v, Result
        end
    end

    return nil, nil
end

local function LobbyModules(Test: Types.TestBase): { ModuleScript }
    local What: string = "loaded modules with functions"

    return {
        Lobby.NeedFixture(Test, "Shared", "Modules.Loaded", What),
        Lobby.NeedFixture(Test, "Shared", "Modules.Action", What),
        Lobby.NeedFixture(Test, "Shared", "Modules.Nested.Inner", What),
    }
end

local function DefaultModules(): { ModuleScript }
    local Main: ModuleScript?, Loader: Instance? = GameModules.PlayerModule()
    local Modules: { ModuleScript } = {}

    if not Main or not Loader then
        return Modules
    end

    table.insert(Modules, Main)

    for _, Name: string in { "CameraModule", "ControlModule" } do
        local Child: Instance? = Main:FindFirstChild(Name)

        if Child and Child:IsA("ModuleScript") then
            table.insert(Modules, Child)
        end
    end

    return Modules
end

local function ListModules(Test: Types.TestBase): { ModuleScript }
    if Lobby.Exists() then
        return LobbyModules(Test)
    end

    local Loaded: { ModuleScript } = GameModules.Loaded(Test)

    return #Loaded > 0 and Loaded or DefaultModules()
end

local function FunctionOf(Game: Witness.Globals, Module: ModuleScript): Function?
    for _, v: Function in GameModules.Functions(GameModules.Require(Module)) do
        if rawget(Game.getfenv(v), "script") == Module then
            return v
        end
    end

    return nil
end

local function FindModules(Test: Types.TestBase, Count: number): { LoadedModule }
    local Game, Found: { LoadedModule } = Witness.Game(Test), {}

    for _, v: ModuleScript in ListModules(Test) do
        local Function: Function? = FunctionOf(Game, v)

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

function Environment.Modules(Test: Types.TestBase, Count: number): { LoadedModule }
    local Found: { LoadedModule } = FindModules(Test, Count)

    if #Found < Count then
        Test:Skip(`the check found {#Found} of the {Count} loaded ModuleScripts with a Luau function that it needs`)
    end

    return Found
end

function Environment.CheckSharedGlobal(Test: Types.TestBase, Name: string, Value: unknown): ()
    local Game = Witness.Game(Test)

    Test:Equal(Game[Name], Value, "the global in the environment of a game script")
    Test:Equal(rawget(Game, Name), nil, "the global in the own table of this script, because all scripts must share it")

    for _, v: LoadedModule in FindModules(Test, 3) do
        Test:Equal(Game.getfenv(v.Function)[Name], Value, `the global in the module {v.Module.Name}`)
    end
end

local function FindsLobbyFunction(Test: Types.TestBase, Search: (Options: Options) -> unknown): ()
    local Info, Texts: { unknown } = Witness.Game(Test).debug.info, {}

    for _, v: any in next, Test:Type(Search({ Name = "TestbedKeeper" }), "table", "the result") do
        if type(v) == "function" and Info(v, "n") == "TestbedKeeper" then
            local _, Text: unknown = pcall(v)

            table.insert(Texts, type(Text) == "string" and Text or nil)
        end
    end

    Test:True(Judge.HasAnswer(Test, "Function", Texts), "the server knows the text of the found function TestbedKeeper")
end

function Environment.FindsGameFunction(Test: Types.TestBase, Search: (Options: Options) -> unknown): ()
    if Lobby.Exists() then
        FindsLobbyFunction(Test, Search)
        return
    end

    local Function: Function = Environment.Modules(Test, 1)[1].Function
    local List = Search({
        Name = Environment.CheckName(Test, Function),
    })

    Test:Contains(List, Function, "the result, for a function of a game module")
end

local function FindsLobbyTable(Test: Types.TestBase, Search: (Options: Options) -> unknown): ()
    local Texts: { unknown } = {}

    for _, v: any in next, Test:Type(Search({ Keys = { "TestbedTable" } }), "table", "the result") do
        local Text: unknown = type(v) == "table" and rawget(v, "TestbedTable")

        table.insert(Texts, type(Text) == "string" and Text or nil)
    end

    Test:True(
        Judge.HasAnswer(Test, "Table", Texts),
        "the server knows the text of the found table, at the key TestbedTable"
    )
end

function Environment.FindsGameTable(Test: Types.TestBase, Search: (Options: Options) -> unknown): ()
    if Lobby.Exists() then
        FindsLobbyTable(Test, Search)
        return
    end

    local Value: string = Values.RandomName()
    local Object = Witness.Game(Test).table.pack(Value)
    local List = Search({
        Values = { Value },
    })

    Test:Contains(List, Object, "the result, for a table that a function of the game made")
    Test:Equal(Object[1], Value, "the value in the table")
end

local function CheckOwnGlobal(Test: Types.Test): ()
    local Module: ModuleScript? = Lobby.Find("Shared", "Modules.Loaded")

    if not Module then
        return
    end

    local Result = Test:Type(Test.Target(Module), "table", "the environment of the module Loaded")

    Test:Equal(rawget(Result, "TestbedModule"), "loaded", "the global TestbedModule, which the code of the module set")
end

function Environment.CheckModule(Test: Types.Test): ()
    CheckOwnGlobal(Test)

    local Loaded: LoadedModule = Environment.Modules(Test, 1)[1]
    local Result = Test:Type(Test.Target(Loaded.Module), "table", "the environment of a loaded ModuleScript")

    Test:Equal(Result.script, Loaded.Module, "the script global in the result")
    Test:Equal(Result, Witness.Game(Test).getfenv(Loaded.Function), "the environment of a function of the module")
end

function Environment.CheckUnloaded(Test: Types.Test): ()
    local Unused: ModuleScript? = Lobby.Find("Shared", "Modules.NotLoaded")

    Test:GivesNone("a ModuleScript without code", Test.Target, Test:Make("ModuleScript"))
    Test:GivesNone("a new copy of a game module", Test.Target, Scripts.FreshWithFunctions(Test))

    if Unused and Unused:GetAttribute("Ran") == nil then
        Test:GivesNone("the module NotLoaded", Test.Target, Unused)
        Test:Equal(Unused:GetAttribute("Ran"), nil, "the attribute that the module NotLoaded sets when it runs")
    end

    Environment.NeedAnswer(Test)
end

function Environment.CheckRawSearch(Test: Types.Test): ()
    local Meta: Table, Calls: () -> number = Environment.Trap()
    local Trap: Table = setmetatable({}, Meta)
    local Probe: any = setfenv(function() end, Trap)

    Test:Try(Test.Target, Test:Make("ModuleScript"))
    Test:Equal(Calls(), 0, "the number of metamethod calls")
    Test:True(rawequal(getfenv(Probe), Trap), "the function of the check still has its environment")
    Environment.NeedAnswer(Test)
end

function Environment.NeedAnswer(Test: Types.Test): ()
    if Environment.Running(Test.Target) then
        return
    end

    for _, v: LoadedModule in FindModules(Test, 1) do
        local Success: boolean, Result: unknown = pcall(Test.Target, v.Module)

        if Success and type(Result) == "table" then
            return
        end
    end

    Test:Skip(
        `{Test.TargetName} gave no environment for any script of this game, so a call without a result proves nothing`
    )
end

return Environment
