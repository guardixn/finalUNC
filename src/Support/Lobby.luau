local Lobby: {[string]: any} = {}

local function InPlayer(Folder: string): any
    local Player: any = game:GetService("Players").LocalPlayer
    local Container: any = Player and Player:FindFirstChild(Folder)

    return Container and Container:FindFirstChild("Testbed")
end

local Locations: {[string]: () -> any} = {
    Shared = function(): any
        return game:GetService("ReplicatedStorage"):FindFirstChild("Testbed")
    end,
    Scripts = function(): any
        return InPlayer("PlayerScripts")
    end,
    Gui = function(): any
        return InPlayer("PlayerGui")
    end,
    World = function(): any
        return workspace:FindFirstChild("Testbed")
    end
}

function Lobby.Exists(): boolean
    local Shared: any, Scripts: any = Locations.Shared(), Locations.Scripts()
    local Loader: any = Scripts and Scripts:FindFirstChild("Loader")

    return Shared ~= nil and Shared:FindFirstChild("Manifest") ~= nil and Loader ~= nil and Loader:GetAttribute("Ran") == true
end

function Lobby.Find(Location: string, Path: string): any
    if not Lobby.Exists() then
        return nil
    end

    local Current: any = Locations[Location]()

    for Name: string in string.gmatch(Path, "[^%.]+") do
        Current = Current and Current:FindFirstChild(Name)
    end

    return Current
end

function Lobby.Need(Test: any, What: string): ()
    if not Lobby.Exists() then
        Test:Unproven(`only the finalUNC lobby has {What}`)
    end
end

function Lobby.NeedFixture(Test: any, Location: string, Path: string, What: string): any
    Lobby.Need(Test, What)

    return Lobby.Find(Location, Path) or Test:Unproven(`this version of the finalUNC lobby does not have {What}`)
end

return Lobby