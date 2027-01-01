-- Everything outside is only decoration, so this puts invisible solids where players can walk
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Area = require(ReplicatedStorage.Shared.Area)

local Margin: number = 3
local FenceHeight: number = 3.6

return function(Outside: any): string
    local Folder: Folder, Old: Instance? = Instance.new("Folder"), workspace.Bounds:FindFirstChild("Outside")
    Folder.Name = "Outside"
    if Old then
        Old:Destroy()
    end

    local function Add(Name: string, Size: Vector3, Position: CFrame): Part
        local Part: Part = Outside.Add(Folder, Name, Enum.Material.Snow, Color3.new(1, 1, 1), Size, Position)
        Part.Transparency = 1
        Part.CanCollide = true

        return Part
    end

    local function IsNear(Position: Vector3): boolean
        return Area.GetGap(Position.X, Position.Z) < Margin
    end

    -- The ice carries players. Below it the lake is 5 studs deep
    Add("Ice", Vector3.new(2, 236, 236), CFrame.new(Outside.Lake - Vector3.new(0, 1, 0)) * Outside.Upright).Shape =
        Enum.PartType.Cylinder

    local Trees: number = 0
    for _, v: Instance in workspace.Outside.Forest.Near:GetChildren() do
        if v:IsA("BasePart") and IsNear(v.Position) then
            local Wide: number = math.clamp(v.Size.Y * 0.09, 1, 3)
            Add("Trunk", Vector3.new(Wide, v.Size.Y, Wide), v.CFrame)
            Trees += 1
        end
    end

    local Details: Instance = workspace.Outside.Details
    for _, v: Instance in Details.Yard:GetChildren() do
        if v:IsA("MeshPart") then
            local Share: Vector3 = v.Name == "Snowman" and Vector3.new(0.6, 0.95, 0.6) or Vector3.new(0.85, 0.8, 0.85)
            Add(v.Name, v.Size * Share, v.CFrame)
        end
    end

    for _, v: Instance in Details:GetDescendants() do
        if not v:IsA("BasePart") or not IsNear(v.Position) then
            continue
        end

        if v.Name == "Rail" and v:FindFirstAncestor("Fence") then
            local Foot: Vector3 = Outside.GetGround(v.Position.X, v.Position.Z)
            local Flat: Vector3 = v.CFrame.LookVector * Vector3.new(1, 0, 1)
            local Center: Vector3 = Foot + Vector3.new(0, FenceHeight / 2, 0)
            Add("Fence", Vector3.new(0.5, FenceHeight, v.Size.Z), CFrame.lookAt(Center, Center + Flat))
        elseif v.Name == "Post" and v:FindFirstAncestor("Lantern") then
            Add("Post", Vector3.new(7.4, 0.7, 0.7), v.CFrame)
        elseif v.Name == "Rock" or v.Name == "Log" or v:FindFirstAncestor("Deer") then
            Add(v.Name, v.Size * Vector3.new(0.7, 0.8, 0.7), v.CFrame)
        elseif v.Name == "Roof" and v:FindFirstAncestor("WoodPile") then
            local Foot: Vector3 = Outside.GetGround(v.Position.X, v.Position.Z)
            Add("WoodPile", Vector3.new(11.6, 10, 4.6), v.CFrame.Rotation + Foot)
        end
    end

    -- The pier, with a ramp from the shore
    local Pier: Instance, Low: Vector3, High: Vector3 = workspace.Outside.Lake.Pier, Vector3.one * math.huge, -Vector3.one * math.huge
    local Deck: CFrame = CFrame.lookAt(Vector3.new(6, 1.1, -86), Vector3.new(11, 1.1, -124))
    for _, v: Instance in Pier:GetChildren() do
        if v:IsA("BasePart") and v.Name == "Board" then
            local Place: Vector3 = Deck:PointToObjectSpace(v.Position)
            Low, High = Low:Min(Place), High:Max(Place)
        elseif v:IsA("BasePart") and v.Name == "Post" then
            Add("Post", Vector3.new(5.6, 0.9, 0.9), v.CFrame)
        end
    end

    local Long: number, Middle: number = High.Z - Low.Z + 1.3, (High.Z + Low.Z) / 2
    Add("Pier", Vector3.new(6, 0.4, Long), Deck * CFrame.new(0, -0.03, Middle))
    Add("Ramp", Vector3.new(6, 0.4, 6.6), Deck * CFrame.new(0, -1.05, High.Z + 3.6) * CFrame.Angles(math.rad(18), 0, 0))
    Folder.Parent = workspace.Bounds

    return `{Trees} trunks, {#Folder:GetChildren()} solids`
end
