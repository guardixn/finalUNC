local Env = require("@finalUNC/Shared/Env")
local Instances = require("@finalUNC/Support/Instances/Instances")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isnetworkowner">

local MostParts: number = 50
local StillFrames: number = 10

local function FindRoot(Player: Player): BasePart?
    local Root: Instance? = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")

    return Root and Root:IsA("BasePart") and Root or nil
end

local function FindOtherOwner(Player: Player, Root: BasePart): string?
    local Assembly: BasePart, Mode: any = Root.AssemblyRootPart or Root, Env.Read(workspace, "AuthorityMode")

    if Player.Character and not Assembly:IsDescendantOf(Player.Character) then
        return "the character is attached to another object, such as a seat, and another player can own that object"
    elseif Root.Anchored or Assembly.Anchored then
        return "this game anchors the character, and the server owns each anchored part"
    elseif Mode and Mode.Name == "Server" then
        return "this game uses server authority, so the server owns the character"
    end

    return nil
end

local function NeedOwnRoot(Test: Test): BasePart
    local Player, Frames: number = Instances.LocalPlayer(Test), 0

    Test:Until(function(): unknown
        return FindRoot(Player)
    end)

    local Root: BasePart = FindRoot(Player) or Test:Skip("the local player has no character with a HumanoidRootPart")
    local Reason: string? = FindOtherOwner(Player, Root)

    if Reason then
        Test:Skip(Reason)
    end

    local IsLocal: boolean = Test:Until(function(): boolean
        Frames = Root.ReceiveAge == 0 and Frames + 1 or 0

        return Frames >= StillFrames
    end)

    if not IsLocal then
        Test:Skip("ReceiveAge of the character is not 0, so the game gave the character to the server")
    end

    return Root
end

local function IsMovedByClient(Part: BasePart): boolean
    local Model: Model? = Part:FindFirstAncestorOfClass("Model")

    return Part:IsA("Terrain")
        or Part:FindFirstAncestorOfClass("Camera") ~= nil
        or Model ~= nil and game:GetService("Players"):GetPlayerFromCharacter(Model) ~= nil
end

local function AnchoredParts(Test: Test): { BasePart }
    local Fixture: Part? = Lobby.Find("World", "Objects.Anchored")

    if Fixture then
        return { Fixture }
    end

    local All: { BasePart }, List: { BasePart } = {}, {}

    for _, v: Instance in workspace:GetDescendants() do
        if v:IsA("BasePart") and v.Anchored then
            table.insert(All, v)
        end
    end

    for Position = 1, #All, math.max(1, #All // MostParts) do
        if not IsMovedByClient(All[Position]) then
            table.insert(List, All[Position])
        end
    end

    if #List == 0 then
        Test:Skip("this game has no anchored part of the server in workspace")
    end

    return List
end

local function FindForeignPart(Test: Test): BasePart?
    local Player, Candidates: { BasePart? } =
        Instances.LocalPlayer(Test), { Lobby.Find("World", "Objects.Spinner.Rotor") }

    for _, v: Player in game:GetService("Players"):GetPlayers() do
        if v ~= Player then
            table.insert(Candidates, FindRoot(v))
        end
    end

    for _, v: BasePart? in Candidates do
        if v and not v.Anchored and v.ReceiveAge > 0 then
            return v
        end
    end

    return nil
end

local Definition: Types.Definition = {
    Name = "isnetworkowner",
    Category = "Instances",
    Tier = "Extended",
    Aliases = { "is_network_owner" },
    Timeout = 20,
    Purpose = "Tells if this client simulates the physics of a part",
    Signature = "isnetworkowner(Part: BasePart): boolean",
    Cases = {
        {
            Name = "own character gives true",
            Level = "Core",
            Expect = "exactly true for the HumanoidRootPart of the local player",
            Fix = "Compare the network owner address in the part primitive with the address of the local player. Do not call Part:GetNetworkOwner(), because it works only on the server",
            Run = function(Test: Test)
                local Root, Result: unknown = NeedOwnRoot(Test), nil

                Test:Until(function(): boolean
                    Result = Test:Runs("isnetworkowner with the root part", Test.Target, Root)

                    return Result == true
                end)
                Test:True(Result, "the result for the root part of the local player")
            end,
        },
        {
            Name = "anchored part gives false",
            Level = "Core",
            Expect = "exactly false for at least one anchored part of the map, because the server owns all anchored parts",
            Fix = "Do not use ReceiveAge == 0 alone, because it is also 0 for each anchored part. Read the owner, or test Anchored first",
            Run = function(Test: Test)
                local Parts: { BasePart }, Last: unknown = AnchoredParts(Test), nil

                for _, v: BasePart in Parts do
                    Last = Test:Runs("isnetworkowner with an anchored part", Test.Target, v)

                    if Last == false then
                        break
                    end
                end

                Test:False(Last, `the best result for {#Parts} anchored parts`)
            end,
        },
        {
            Name = "loose part of another owner gives false",
            Level = "Strict",
            Expect = "exactly false for the Rotor of the lobby or for the character of another player, because both move and come from the network",
            Fix = "Compare the owner with the local player. A part that is not anchored can belong to another player, so Anchored alone is not enough",
            Run = function(Test: Test)
                Test:Until(function(): unknown
                    return FindForeignPart(Test)
                end, 0.5)

                local Part: BasePart = FindForeignPart(Test)
                    or Test:Skip("this game has no known loose part of the server, and no other player moves near you")
                local Result = Test:Runs(`isnetworkowner with {Part.Name}`, Test.Target, Part)

                Test:False(Result, `the result for {Part.Name}`)
            end,
        },
        {
            Name = "rejects a value that is not a BasePart",
            Level = "Strict",
            Expect = "nil, a string and a table each raise an error",
            Fix = "Check the userdata tag of argument 1 before you read the pointer, and call luaL_argerror",
            Run = function(Test: Test)
                Test:Rejects("isnetworkowner with nil", Test.Target, nil)
                Test:Rejects("isnetworkowner with a string", Test.Target, "Part")
                Test:Rejects("isnetworkowner with a table", Test.Target, {})
            end,
        },
        {
            Name = "rejects an Instance of a wrong class",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a Folder in place of the part raises an error",
            Fix = 'Check IsA("BasePart") before you read the primitive. A Folder has no primitive, so the pointer that you read is garbage',
            Run = function(Test: Test)
                Test:Rejects("isnetworkowner with a Folder", Test.Target, Test:Make("Folder"))
            end,
        },
    },
}

return Definition
