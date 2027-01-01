--!strict
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Area = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Area"))
local Cells = require(script.Parent.Core.Cells)
local Types = require(script.Parent.Core.Types)
local View = require(script.Parent.Core.View)

type Group = {
    Cell: Cells.Cell,
    Size: number,
    Hidden: boolean
}

local Rate: number = 5
local CellSize: number = 8
local BiggestProp: number = 2.6
local SizeStep: number = 0.5
local Slack: number = 4
local MostChanges: number = 120
local OutsideShare: number = 110
local Areas: {string} = {"Furniture", "Christmas"}
local Kept: {string} = {"Bulb", "Flame", "Screen", "Sprig"}

local function Load(Context: Types.Context): {Group}
    local Sizes: {[number]: {BasePart}} = {}
    for _, Name: string in Areas do
        for _, v: Instance in Context.Folder(Name):GetDescendants() do
            if not v:IsA("BasePart") or v.Transparency == 1 or table.find(Kept, v.Name) or v:FindFirstAncestor("Cottage") then
                continue
            end

            local Longest: number = math.max(v.Size.X, v.Size.Y, v.Size.Z)
            if Longest <= BiggestProp then
                local Size: number = math.max(math.ceil(Longest / SizeStep), 1) * SizeStep
                Sizes[Size] = Sizes[Size] or {}
                table.insert(Sizes[Size], v)
            end
        end
    end

    local Groups: {Group} = {}
    for Size: number, Parts: {BasePart} in Sizes do
        for _, Cell: Cells.Cell in Cells.Split(Parts, CellSize) do
            table.insert(Groups, {Cell = Cell, Size = Size, Hidden = false})
        end
    end

    return Groups
end

local function Show(Group: Group, Hidden: boolean): ()
    Group.Hidden = Hidden
    for _, v: BasePart in Group.Cell.Parts do
        v.LocalTransparencyModifier = Hidden and 1 or 0
    end
end

local function Start(Context: Types.Context): ()
    local Groups: {Group} = Load(Context)
    local Share: number, Next: number = math.huge, 1
    local Hides: boolean = false

    Context.OnQuality(function(Settings: Types.Settings)
        Share = Settings.Props
    end)
    Context.Every("Props", Rate, function()
        local Changes: number = 0
        local Reach: number = Area.IsIndoors(View.Position()) and Share or math.min(Share, OutsideShare)
        for _ = 1, #Groups do
            local Group: Group = Groups[Next]
            local Distance: number = View.Distance(Group.Cell.Center) - Group.Cell.Radius
            local Hidden: boolean = Distance > Reach * Group.Size + (Group.Hidden and 0 or Slack)

            Next = Next % #Groups + 1
            if Hidden ~= Group.Hidden then
                Show(Group, Hidden)
                Changes += #Group.Cell.Parts
                if Changes > MostChanges then
                    return
                end
            end
        end
    end, function()
        Hides = Hides or Share < math.huge or not Area.IsIndoors(View.Position())

        return Hides
    end)
end

return {Start = Start}