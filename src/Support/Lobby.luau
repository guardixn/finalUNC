local Types = require("@finalUNC/Types")

export type Location = "Shared" | "Scripts" | "Gui" | "World"

-- The class of each fixture, see place/TESTBED.md. Any other path gives an Instance.
export type Fixtures = {
    ["Actors.Parallel.Worker"]: LocalScript,
    ["Modules.Action"]: ModuleScript,
    ["Modules.Config"]: ModuleScript,
    ["Modules.Loaded"]: ModuleScript,
    ["Modules.Nested.Inner"]: ModuleScript,
    ["Modules.NotLoaded"]: ModuleScript,
    ["Modules.Sealed"]: ModuleScript,
    ["Modules.Tables"]: ModuleScript,
    ["Modules.TwinChanged"]: ModuleScript,
    ["Modules.TwinOne"]: ModuleScript,
    ["Modules.TwinTwo"]: ModuleScript,
    ["Objects.Anchored"]: Part,
    ["Objects.Caller"]: BindableFunction,
    ["Objects.ClickNear.Detector"]: ClickDetector,
    ["Objects.Sealed"]: BindableFunction,
    ["Objects.Signals.Pair"]: BindableEvent,
    ["Objects.Signals.Three"]: BindableEvent,
    ["Objects.Silent"]: TextBox,
    ["Objects.Spinner.Rotor"]: Part,
    ["Objects.TouchPad"]: Part,
    ["Objects.Unset"]: BindableFunction,
    ["Objects.Witness"]: BindableFunction,
    ["Remotes.Ask"]: RemoteFunction,
    ["Remotes.Echo"]: RemoteEvent,
    ["Remotes.Judge"]: RemoteFunction,
    ["Scripts.ClientContext"]: Script,
    Caller: LocalScript,
    Disabled: LocalScript,
    Empty: LocalScript,
    Input: LocalScript,
    ServerOnly: Script,
    Stopped: LocalScript,
    Vault: LocalScript,
    Waiting: LocalScript,
    Wheel: Frame,
    [string]: Instance,
}

type LobbyModule = {
    Exists: () -> boolean,
    Find: <K>(Location: Location, Path: K | "") -> index<Fixtures, K>?,
    Need: (Test: Types.TestBase, What: string) -> (),
    NeedFixture: <K>(Test: Types.TestBase, Location: Location, Path: K | "", What: string) -> index<Fixtures, K>,
}

local function InPlayer(Folder: string): Instance?
    local Player: Player? = game:GetService("Players").LocalPlayer
    local Container: Instance? = Player and Player:FindFirstChild(Folder)

    return Container and Container:FindFirstChild("Testbed")
end

local Locations: { [Location]: () -> Instance? } = {
    Shared = function(): Instance?
        return game:GetService("ReplicatedStorage"):FindFirstChild("Testbed")
    end,
    Scripts = function(): Instance?
        return InPlayer("PlayerScripts")
    end,
    Gui = function(): Instance?
        return InPlayer("PlayerGui")
    end,
    World = function(): Instance?
        return workspace:FindFirstChild("Testbed")
    end,
}

local function Exists(): boolean
    local Shared: Instance?, Scripts: Instance? = Locations.Shared(), Locations.Scripts()
    local Loader: Instance? = Scripts and Scripts:FindFirstChild("Loader")

    return Shared ~= nil
        and Shared:FindFirstChild("Manifest") ~= nil
        and Loader ~= nil
        and Loader:GetAttribute("Ran") == true
end

local function Find(Location: Location, Path: string): any
    if not Exists() then
        return nil
    end

    local Current: Instance? = Locations[Location]()

    for Name: string in string.gmatch(Path, "[^%.]+") do
        Current = Current and Current:FindFirstChild(Name)
    end

    return Current
end

local function Need(Test: Types.TestBase, What: string): ()
    if not Exists() then
        Test:Unproven(`only the finalUNC lobby has {What}`)
    end
end

local function NeedFixture(Test: Types.TestBase, Location: Location, Path: string, What: string): any
    Need(Test, What)

    return Find(Location, Path) or Test:Unproven(`this version of the finalUNC lobby does not have {What}`)
end

local Lobby: LobbyModule = {
    Exists = Exists,
    Find = Find,
    Need = Need,
    NeedFixture = NeedFixture,
}

return Lobby
