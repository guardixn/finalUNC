--!strict
local CollectionService: CollectionService = game:GetService("CollectionService")

local Types = require(script.Parent.Core.Types)

type Leaf = {
    Parts: {BasePart},
    Homes: {CFrame},
    Places: {CFrame},
    Hinge: CFrame,
    Swing: number
}
type Door = {
    Part: BasePart,
    Leaves: {Leaf},
    Turn: number
}

local Speed: number = 1.5

local function GetLeaf(Holder: Instance): Leaf
    local Leaf: Leaf = {
        Parts = {},
        Homes = {},
        Places = {},
        Hinge = Holder:GetAttribute("Hinge") :: CFrame,
        Swing = Holder:GetAttribute("Swing") :: number
    }

    for _, v: Instance in Holder:GetDescendants() do
        if v:IsA("BasePart") then
            table.insert(Leaf.Parts, v)
            Leaf.Homes[#Leaf.Parts] = Leaf.Hinge:ToObjectSpace(v.CFrame)
        end
    end

    return Leaf
end

local function Draw(Door: Door): ()
    local Share: number = Door.Turn * Door.Turn * (3 - 2 * Door.Turn)
    for _, v: Leaf in Door.Leaves do
        local Hinge: CFrame = v.Hinge * CFrame.Angles(0, v.Swing * Share, 0)
        for Index: number, Home: CFrame in v.Homes do
            v.Places[Index] = Hinge * Home
        end

        workspace:BulkMoveTo(v.Parts, v.Places, Enum.BulkMoveMode.FireCFrameChanged)
    end
end

local function AddDoor(Context: Types.Context, Part: BasePart): ()
    local Door: Door = {Part = Part, Leaves = {}, Turn = 0}
    for _, v: Instance in CollectionService:GetTagged("DoorLeaf") do
        if v:GetAttribute("Door") == Part:GetAttribute("Door") then
            table.insert(Door.Leaves, GetLeaf(v))
        end
    end

    Context.Every(`Door {Part:GetAttribute("Door")}`, 0, function(DeltaTime: number)
        local Way: number = Part:GetAttribute("Open") and 1 or -1
        Door.Turn = math.clamp(Door.Turn + Way * DeltaTime * Speed, 0, 1)
        Draw(Door)
    end, function()
        return Door.Turn ~= (Part:GetAttribute("Open") and 1 or 0)
    end)
end

local function Start(Context: Types.Context): ()
    for _, v: Instance in CollectionService:GetTagged("Door") do
        if v:IsA("BasePart") then
            AddDoor(Context, v)
        end
    end
end

return {Start = Start}
