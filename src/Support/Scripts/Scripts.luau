local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local GameModules = require("@finalUNC/Support/Scripts/GameModules")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Function = ExecutorTypes.Function
type Table = ExecutorTypes.Table
type ReadScript = (Script: CodeScript) -> string

export type CodeScript = LocalScript | ModuleScript | Script

type Path = {
    Name: string,
    Parent: string,
}

type DefaultScript = {
    Script: LocalScript,
    Text: string?,
}

export type Survey = {
    Set: { [unknown]: boolean },
    Count: number,
    Repeated: unknown,
    Strange: unknown,
    Core: unknown,
    Other: unknown,
}

local Scripts = {}

local ReadsForProof: number, CopiesForProof: number = 6, 2

local Config: Table = {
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

local DataModule: Path = { Name = "VehicleCameraConfig", Parent = "VehicleCamera" }

local ModulesWithFunctions: { Path } = {
    { Name = "ConnectionUtil", Parent = "CommonUtils" },
    { Name = "BaseOcclusion", Parent = "CameraModule" },
    { Name = "AtomicBinding", Parent = "RbxCharacterSounds" },
}

local ModulesThatNeedParent: { Path } = {
    { Name = "Keyboard", Parent = "ControlModule" },
    { Name = "Poppercam", Parent = "CameraModule" },
}

local ClientScripts: { string } = { "Animate", "RbxCharacterSounds", "PlayerScriptsLoader" }

local function FindDefaults(Paths: { Path }): { ModuleScript }
    local Found: { ModuleScript } = {}

    for _, v: Path in Paths do
        local Module: ModuleScript? = GameModules.FindDefault(v.Name, v.Parent)

        if Module then
            table.insert(Found, Module)
        end
    end

    return Found
end

function Scripts.Modules(): { ModuleScript }
    local First: ModuleScript?, Second: ModuleScript? =
        Lobby.Find("Shared", "Modules.Config"), Lobby.Find("Shared", "Modules.TwinOne")

    if First and Second then
        return { First, Second }
    end

    return FindDefaults({ DataModule, table.unpack(ModulesWithFunctions) })
end

local function CopyOf<T>(Test: Types.TestBase, Source: T & Instance): T
    local Copy = Source:Clone() or Test:Skip("this script of the game cannot be copied")

    Test:Type(Copy, "Instance", "the clone of a script of the game")
    Test:Defer(function(): ()
        Copy:Destroy()
    end)
    Copy:ClearAllChildren()
    Copy.Name = Test:Random()

    return Copy
end

local function CopyOfFirst(Test: Types.TestBase, Sources: { ModuleScript }, Position: number): ModuleScript
    local Source: ModuleScript = Sources[Position]
        or Test:Skip("this game does not have the default Roblox modules that this check copies")

    return CopyOf(Test, Source)
end

function Scripts.Fresh(Test: Types.TestBase, Position: number?): ModuleScript
    return CopyOfFirst(Test, Scripts.Modules(), Position or 1)
end

function Scripts.FreshWithFunctions(Test: Types.TestBase): ModuleScript
    local Loaded: ModuleScript? = Lobby.Find("Shared", "Modules.Loaded")

    return CopyOfFirst(Test, Loaded and { Loaded } or FindDefaults(ModulesWithFunctions), 1)
end

local function FindClientScripts(): { LocalScript }
    local Player: Player? = game:GetService("Players").LocalPlayer
    local Character: Model?, Folder: PlayerScripts? = Player and Player.Character, GameModules.PlayerScripts()
    local Found: { LocalScript } = {}

    for _, Name: string in ClientScripts do
        local Script: Instance? = Character and Character:FindFirstChild(Name) or Folder and Folder:FindFirstChild(Name)

        if Script and Script:IsA("LocalScript") then
            table.insert(Found, Script)
        end
    end

    return Found
end

function Scripts.Client(Test: Types.TestBase): LocalScript
    return Lobby.Find("Scripts", "Waiting")
        or FindClientScripts()[1]
        or Test:Skip("this game does not have the default Roblox LocalScripts that this check reads")
end

function Scripts.FreshClient(Test: Types.TestBase): LocalScript
    return CopyOf(Test, Scripts.Client(Test))
end

local function KnownText(Script: LocalScript): string?
    local Folder: Instance? = Script.Parent

    if Script.Name == "RbxCharacterSounds" and Script:FindFirstChild("AtomicBinding") then
        return "AtomicBinding"
    elseif Script.Name == "PlayerScriptsLoader" and Folder and Folder:FindFirstChild("PlayerModule") then
        return "PlayerModule"
    end

    return nil
end

local function NeedDefaultScripts(Test: Types.TestBase): { DefaultScript }
    local Found: { DefaultScript } = {}

    for _, v: LocalScript in FindClientScripts() do
        local Text: string? = KnownText(v)

        if Text or v.Name == "Animate" then
            table.insert(Found, {
                Script = v,
                Text = Text,
            })
        end
    end

    if #Found < 2 then
        Test:Unproven("this game does not have two default Roblox LocalScripts, whose code this check knows")
    end

    return Found
end

local function CheckDefaultTexts(Test: Types.TestBase, Read: ReadScript): ()
    local Known: { DefaultScript }, Picked: { DefaultScript } = NeedDefaultScripts(Test), {}

    for Position: number = 1, ReadsForProof do
        Picked[Position] = Known[Position] or Known[Values.RandomNumber(1, #Known)]
    end

    for _, v: DefaultScript in Values.Shuffle(Picked) do
        local Result: string = Read(CopyOf(Test, v.Script))

        for _, Other: DefaultScript in Known do
            if Other.Text then
                Test:Equal(
                    string.find(Result, Other.Text, 1, true) ~= nil,
                    Other == v,
                    `whether the result for a copy of {v.Script.Name} with another name has the text "{Other.Text}"`
                )
            end
        end
    end
end

function Scripts.CheckCode(Test: Types.TestBase, Read: ReadScript): ()
    if Lobby.Exists() then
        Judge.CheckPages(Test, Judge.Pages(Test), Read)
    else
        CheckDefaultTexts(Test, Read)
    end
end

local function NeedDifferentScripts(Test: Types.TestBase): { CodeScript }
    local Found: { CodeScript } = {}

    if Lobby.Exists() then
        local Pages: { ModuleScript } = Values.Shuffle(Judge.Pages(Test))

        return { Pages[1], Pages[2], Pages[3] }
    end

    for _, v: LocalScript in FindClientScripts() do
        table.insert(Found, v)
    end

    if #Found < 2 then
        Test:Unproven("this game does not have two default Roblox LocalScripts, whose code is different")
    end

    return Found
end

function Scripts.CheckSameCode(Test: Types.TestBase, Read: ReadScript): ()
    local Name: string, Copies: { { Copy: CodeScript, Source: CodeScript } } = Test:Random(), {}
    local Owners: { [string]: Instance }, Results: { [Instance]: string } = {}, {}

    for _, Source: CodeScript in NeedDifferentScripts(Test) do
        for _ = 1, CopiesForProof do
            local Copy = CopyOf(Test, Source)

            Copy.Name = Name
            table.insert(Copies, {
                Copy = Copy,
                Source = Source,
            })
        end
    end

    for _, v: { Copy: CodeScript, Source: CodeScript } in Values.Shuffle(Copies) do
        local Result: string = Read(v.Copy)

        Test:Equal(
            Owners[Result] or v.Source,
            v.Source,
            `the script whose copies give the same result as a copy of {v.Source.Name}`
        )
        Test:True(
            Result == (Results[v.Source] or Result),
            `the results for two copies of {v.Source.Name} without a parent are equal`
        )
        Owners[Result], Results[v.Source] = v.Source, Result
    end
end

function Scripts.LoadInGame(Test: Types.TestBase, Module: ModuleScript): boolean
    local Require = Witness.Game(Test).require

    return Witness.Run(Test, function(): boolean
        return (pcall(Require, Module))
    end)
end

function Scripts.FailInGame(Test: Types.TestBase): ModuleScript
    for _, v: ModuleScript in FindDefaults(ModulesThatNeedParent) do
        local Copy: ModuleScript = CopyOf(Test, v)

        if not Scripts.LoadInGame(Test, Copy) then
            return Copy
        end
    end

    return Test:Skip("this game has no default Roblox module that raises an error when it has no parent")
end

function Scripts.Functions(Value: unknown): { Function }
    local Found: { Function } = {}

    for _, v: any in next, (type(Value) == "table" and Value or { Value }) do
        if type(v) == "function" then
            table.insert(Found, v)
        end
    end

    return Found
end

function Scripts.Data(Test: Types.TestBase): (ModuleScript, Table)
    local Module: ModuleScript = Scripts.Fresh(Test)

    if Lobby.Find("Shared", "Modules.Config") then
        return Module, Config
    elseif not GameModules.FindDefault(DataModule.Name, DataModule.Parent) then
        Test:Skip("this game does not have the module VehicleCameraConfig, which is a table without functions")
    end

    return Module, GameModules.Need(Test, Module)
end

function Scripts.Twins(Test: Types.TestBase): (ModuleScript, ModuleScript, ModuleScript)
    local What: string = "two equal modules and one that differs in one number"

    return Lobby.NeedFixture(Test, "Shared", "Modules.TwinOne", What),
        Lobby.NeedFixture(Test, "Shared", "Modules.TwinTwo", What),
        Lobby.NeedFixture(Test, "Shared", "Modules.TwinChanged", What)
end

function Scripts.Words(Value: Table): { string }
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

function Scripts.Owns(Script: unknown): boolean
    local Caller: LocalScript? = Lobby.Find("Scripts", "Caller")

    if Caller then
        return Script == Caller
    end

    local Module: ModuleScript?, Loader: Instance? = GameModules.PlayerModule()

    if typeof(Script) ~= "Instance" or not Module then
        return false
    end

    return Script == Module or Script == Loader or Script:IsDescendantOf(Module)
end

function Scripts.HideScript(Test: Types.TestBase): (() -> ())?
    local Hidden: { { Space: Table, Script: Instance } }, Level: number = {}, 0
    local Spaces: { Table } = { getfenv(0) }

    repeat
        Level += 1

        local Function: Function? = debug.info(Level, "f")

        if Function and debug.info(Function, "s") ~= "[C]" then
            table.insert(Spaces, getfenv(Function))
        end
    until not Function

    for _, v: Table in Spaces do
        local Script: any = rawget(v, "script")

        if Scripts.Owns(Script) then
            table.insert(Hidden, {
                Space = v,
                Script = Script,
            })
            rawset(v, "script", nil)
        end
    end

    local function Show(): ()
        for _, v: { Space: Table, Script: Instance } in Hidden do
            rawset(v.Space, "script", v.Script)
        end

        table.clear(Hidden)
    end

    Test:Defer(Show)

    return #Hidden > 0 and Show or nil
end

function Scripts.NeedGameCall(Test: Types.TestBase): ()
    Witness.Run(Test, function(): () end)
end

local function IsHiddenModule(Module: any): boolean
    return Module.Name == "TestbedCopy" and Module.Parent == nil
end

function Scripts.CheckHiddenModule(Test: Types.TestBase, List: Table): ()
    local Hidden: ModuleScript? = nil

    Judge.NeedSession(Test)

    for _, v: any in next, List do
        local Success: boolean, IsHidden: boolean = pcall(IsHiddenModule, v)

        if Success and IsHidden then
            Hidden = v
        end
    end

    local Module = Test:Type(Hidden, "Instance", "the entry for the module TestbedCopy, which has no parent")
    local Value = Module:IsA("ModuleScript") and GameModules.Need(Test, Module)

    Judge.CheckAnswer(
        Test,
        "Module",
        type(Value) == "table" and rawget(Value, "Secret"),
        "the text that this module holds"
    )
end

local function IsAnyLoaded(Root: Instance, IsLoaded: (Module: ModuleScript) -> boolean): boolean
    for _, v: Instance in Root:GetDescendants() do
        if v:IsA("ModuleScript") and v.Name ~= "ControlModule" and IsLoaded(v) then
            return true
        end
    end

    return Root:IsA("ModuleScript") and IsLoaded(Root)
end

local function IsRunning(Script: Instance?): boolean
    return Script ~= nil and Script:IsA("BaseScript") and Script.Enabled
end

function Scripts.LoadedByGame(Test: Types.TestBase, IsLoaded: (Module: ModuleScript) -> boolean): boolean
    local Loaded: ModuleScript?, Inner: ModuleScript? =
        Lobby.Find("Shared", "Modules.Loaded"), Lobby.Find("Shared", "Modules.Nested.Inner")

    if Loaded and Inner then
        return IsLoaded(Loaded) and IsLoaded(Inner)
    end

    local Module: ModuleScript?, Loader: Instance? = GameModules.PlayerModule()
    local Folder: PlayerScripts? = GameModules.PlayerScripts()
    local Sounds: Instance? = Folder and Folder:FindFirstChild("RbxCharacterSounds")

    if
        not Module
        or not Sounds
        or not Sounds:FindFirstChild("AtomicBinding")
        or not IsRunning(Sounds)
        or not IsRunning(Loader)
    then
        return Test:Skip("this game does not have the default player scripts")
    end

    return Test:Until(function(): boolean
        return IsAnyLoaded(Module, IsLoaded) or IsAnyLoaded(Sounds, IsLoaded)
    end)
end

local function ReadClass(Object: any): (boolean, string)
    return Object:IsA("LuaSourceContainer"), Object.ClassName
end

function Scripts.Survey(Test: Types.TestBase, List: unknown, What: string): Survey
    local Result: Survey = {
        Set = {},
        Count = 0,
    }

    for _, v: unknown in next, Test:Type(List, "table", What) do
        local Success: boolean, IsScript: boolean, ClassName: string = pcall(ReadClass, v)

        Result.Count += 1

        if Result.Set[v] then
            Result.Repeated = Result.Repeated or v
        end

        if typeof(v) ~= "Instance" or Success and not IsScript then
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

function Scripts.NeedModule(Test: Types.TestBase): ()
    if not Scripts.Modules()[1] then
        Test:Skip("the result is correct, but this game has no default Roblox module to prove that the function works")
    end
end

function Scripts.GivesNone(Test: Types.Test, What: string, Value: unknown): ()
    Test:GivesNone(What, Test.Target, Value)
    Scripts.NeedModule(Test)
end

local function IsPlain(Value: unknown): boolean
    return type(Value) == "number" or type(Value) == "string" or type(Value) == "boolean"
end

function Scripts.Compare(Test: Types.TestBase, Got: unknown, Want: Table, What: string): ()
    local Result: Table = Test:Type(Got, "table", What)

    for Key: unknown, Value: unknown in next, Want do
        local Field: string = `the field {tostring(Key)} of {What}`

        Test:Equal(typeof(rawget(Result, Key)), typeof(Value), `the type of {Field}`)

        if IsPlain(Value) then
            Test:Equal(rawget(Result, Key), Value, Field)
        end
    end

    for Key: unknown in next, Result do
        Test:Differs(rawget(Want, Key), nil, `the field {tostring(Key)} of the original value`)
    end
end

return Scripts
