--!strict
local Types = require(script.Parent.Core.Types)
local View = require(script.Parent.Core.View)

-- Roblox itself leaves out what is beside or behind the camera. This is for what is in front of it but behind walls:
-- from far away, the windows of the second cabin only glow, and nobody can see the furniture
type Room = {
    Parts: {BasePart},
    Shown: boolean,
    Index: number
}

local ShowStep: number, HideStep: number = 100, 25
local CottageReach: number = 105

local function GetParts(Root: Instance, Name: string?): {BasePart}
    local Parts: {BasePart} = {}
    for _, v: Instance in Root:GetDescendants() do
        if v:IsA("BasePart") and v.Transparency < 1 and (not Name or v.Name == Name) then
            table.insert(Parts, v)
        end
    end

    return Parts
end

-- A few parts in each frame, so that nothing stutters
local function Show(Room: Room, IsShown: boolean): ()
    if IsShown ~= Room.Shown then
        Room.Shown, Room.Index = IsShown, 1
    end

    local Last: number = math.min(Room.Index + (IsShown and ShowStep or HideStep) - 1, #Room.Parts)
    for Index = Room.Index, Last do
        Room.Parts[Index].LocalTransparencyModifier = IsShown and 0 or 1
    end

    Room.Index = Last + 1
end

local function Start(Context: Types.Context): ()
    local Cottage: Instance = Context.Folder("Outside"):WaitForChild("SecondCabin")
    local Door: Instance = Context.Folder("Bounds"):WaitForChild("Cottage"):WaitForChild("Blocker")
    local Furniture: Instance = Context.Folder("Furniture"):WaitForChild("Cottage")
    local Center: Vector3 = Cottage:GetAttribute("Center") :: Vector3
    local Inside: Room = {Parts = GetParts(Furniture), Shown = true, Index = 1}
    local Panes: Room = {Parts = GetParts(Cottage, "Pane"), Shown = true, Index = 1}

    Context.Every("Rooms", 0, function()
        local IsNear: boolean = View.Distance(Center) < CottageReach or Door:GetAttribute("Open") == true
        Show(Inside, IsNear)
        Show(Panes, not IsNear)
    end)
end

return {Start = Start}
