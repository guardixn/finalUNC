--!strict
local Cells = require(script.Parent.Parent.Core.Cells)
local Types = require(script.Parent.Parent.Core.Types)
local View = require(script.Parent.Parent.Core.View)

local Rate: number = 15
local CellSize: number = 14
local Reach: number = 48

local Candles = {}

local function StartCell(Context: Types.Context, Cell: Cells.Cell): ()
    local Homes: {CFrame}, Places: {CFrame} = {}, {}
    for Index: number, v: BasePart in Cell.Parts do
        Homes[Index], Places[Index] = v.CFrame, v.CFrame
    end

    Context.Every("Candles", Rate, function(_: number, Time: number)
        for Index: number, v: CFrame in Homes do
            local Sway: number = math.noise(Time * 1.7, v.X * 3.1 + v.Z) * 0.35
            local Lift: number = math.noise(Time * 4.3, v.X * 7.7 + v.Z) * 0.05
            Places[Index] = v * CFrame.Angles(Sway * 0.6, 0, Sway) * CFrame.new(0, Lift, 0)
        end

        workspace:BulkMoveTo(Cell.Parts, Places, Enum.BulkMoveMode.FireCFrameChanged)
    end, function()
        return View.Near(Cell.Center, Cell.Radius, Reach)
    end)
end

function Candles.Start(Context: Types.Context, Folder: Instance): ()
    local Flames: {BasePart} = {}
    for _, v: Instance in Folder:GetChildren() do
        if v.Name == "Flame" and v:IsA("BasePart") then
            table.insert(Flames, v)
        end
    end

    for _, v: Cells.Cell in Cells.Split(Flames, CellSize) do
        StartCell(Context, v)
    end
end

return Candles