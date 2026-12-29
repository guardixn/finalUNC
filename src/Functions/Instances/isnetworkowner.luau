local Instances = require("@finalUNC/Support/Instances")
local Lobby = require("@finalUNC/Support/Lobby")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isnetworkowner">

local function RootPart(Test: Test): any
    local Player = Instances.LocalPlayer(Test)
    local Found: any

    Test:Until(function()
        Found = Player.Character and Player.Character:FindFirstChild("HumanoidRootPart")

        return Found
    end)

    if not Found then
        Test:Skip("the local player has no character with a HumanoidRootPart")
    end

    local Assembly: any = Found.AssemblyRootPart

    if Assembly and not Assembly:IsDescendantOf(Player.Character) then
        Test:Skip("the character is attached to another object, such as a seat, and another player can own that object")
    end

    if Found.Anchored or Assembly and Assembly.Anchored then
        Test:Skip("this game anchors the character, and the server owns each anchored part")
    end

    local Success: boolean, Mode: any = pcall(function()
        return workspace.AuthorityMode
    end)

    if Success and Mode.Name == "Server" then
        Test:Skip("this game uses server authority, so the server owns the character")
    end

    local Frames: number = 0

    if
        not Test:Until(function()
            Frames = Found.ReceiveAge == 0 and Frames + 1 or 0

            return Frames >= 10
        end)
    then
        Test:Skip("ReceiveAge of the character is not 0, so the game gave the character to the server")
    end

    return Found
end

local function AnchoredParts(Test: Test): { any }
    local Fixture = Lobby.Find("World", "Objects.Anchored")

    if Fixture then
        return { Fixture }
    end

    local All: { any }, List: { any } = {}, {}
    local Players = Instances.Service(Test, "Players")

    for _, v: any in workspace:GetDescendants() do
        if v:IsA("BasePart") and v.Anchored and not v:IsA("Terrain") then
            table.insert(All, v)
        end
    end

    for Position = 1, #All, math.max(1, #All // 50) do
        local Model: any = All[Position]:FindFirstAncestorOfClass("Model")

        if Model and Players:GetPlayerFromCharacter(Model) or All[Position]:FindFirstAncestorOfClass("Camera") then
            continue
        end

        table.insert(List, All[Position])
    end

    if #List == 0 then
        Test:Skip("this game has no anchored part of the server in workspace")
    end

    return List
end

local function ForeignPart(Test: Test): any
    local LocalPlayer = Instances.LocalPlayer(Test)
    local Rotor = Lobby.Find("World", "Objects.Spinner.Rotor")

    if Rotor and Rotor.ReceiveAge > 0 then
        return Rotor
    end

    for _, v: any in Instances.Service(Test, "Players"):GetPlayers() do
        local Part: any = v ~= LocalPlayer and v.Character and v.Character:FindFirstChild("HumanoidRootPart")

        if Part and not Part.Anchored and Part.ReceiveAge > 0 then
            return Part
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
                local Part = RootPart(Test)
                local Result: any

                Test:Until(function()
                    Result = Test:Runs("isnetworkowner with the root part", Test.Target, Part)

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
                local Parts: { any } = AnchoredParts(Test)
                local Last: any

                for _, v: any in Parts do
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
                local Part: any

                Test:Until(function()
                    Part = ForeignPart(Test)

                    return Part
                end, 0.5)

                if not Part then
                    Test:Skip("this game has no known loose part of the server, and no other player moves near you")
                end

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
