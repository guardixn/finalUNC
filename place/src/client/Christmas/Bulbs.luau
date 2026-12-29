--!strict
local Cells = require(script.Parent.Parent.Core.Cells)
local Types = require(script.Parent.Parent.Core.Types)
local View = require(script.Parent.Parent.Core.View)

type Group = {
    Cell: Cells.Cell,
    Phases: {number},
    Shown: {number}
}

local Rate: number = 20
local Turns: number = 4
local CellSize: number = 12
local Reach: number = 75
local Shades: number = 20
local Speed: number = 1.3
local Dim: Color3 = Color3.fromRGB(98, 52, 30)
local Bright: Color3 = Color3.fromRGB(204, 138, 94)
local DanceTurns: number = 2
local Hues: {Color3} = {
    Color3.fromRGB(214, 126, 46),
    Color3.fromRGB(200, 34, 26),
    Color3.fromRGB(34, 156, 58),
    Color3.fromRGB(44, 92, 206)
}

local Power: number, Beat: number = 0, 0
local Palettes: {{[number]: Color3}} = {}

local Bulbs = {}

local function NewPalette(Low: Color3, High: Color3): {[number]: Color3}
    local Colors: {[number]: Color3} = {}
    for Index = 0, Shades do
        Colors[Index] = Low:Lerp(High, 0.12 + 0.88 * Index / Shades)
    end

    return Colors
end

function Bulbs.Dance(Share: number, Count: number): ()
    Power, Beat = Share, Count
    if Share > 0 and #Palettes == 0 then
        for Index: number, v: Color3 in Hues do
            Palettes[Index] = NewPalette(v:Lerp(Color3.new(), 0.7), v)
        end
    end
end

local function GetPhase(Position: Vector3): number
    return Position:Dot(Vector3.new(0.31, 0.43, 0.27)) + math.noise(Position.X, Position.Y, Position.Z) * 3
end

local function Load(Folder: Instance): {Group}
    local Parts: {BasePart} = {}
    for _, v: Instance in Folder:GetDescendants() do
        if v.Name == "Bulb" and v:IsA("BasePart") then
            table.insert(Parts, v)
        end
    end

    local Groups: {Group} = {}
    for _, Cell: Cells.Cell in Cells.Split(Parts, CellSize) do
        local Group: Group = {Cell = Cell, Phases = {}, Shown = {}}
        for Index: number, v: BasePart in Cell.Parts do
            Group.Phases[Index], Group.Shown[Index] = GetPhase(v.Position), -1
        end

        table.insert(Groups, Group)
    end

    return Groups
end

local function Draw(Group: Group, Colors: {[number]: Color3}, Turn: number, Time: number): ()
    local Parts: {BasePart}, Phases: {number}, Shown: {number} = Group.Cell.Parts, Group.Phases, Group.Shown
    for Index = Turn, #Parts, Turns do
        local Shade: number = math.round((0.5 + 0.5 * math.sin(Time * Speed + Phases[Index])) * Shades)
        if Shown[Index] ~= Shade then
            Shown[Index] = Shade
            Parts[Index].Color = Colors[Shade]
        end
    end
end

local function DrawDance(Group: Group, Turn: number): ()
    local Parts: {BasePart}, Phases: {number}, Shown: {number} = Group.Cell.Parts, Group.Phases, Group.Shown
    local Hue: number = math.floor(Beat / 4 + Group.Cell.Center.X * 0.05) % #Hues + 1
    local Wave: number = (Beat / 2 - Group.Cell.Center.X * 0.03) * math.pi * 2
    for Index = Turn, #Parts, DanceTurns do
        local Level: number = 0.5 + 0.5 * math.sin(Wave - Phases[Index] * 0.4)
        local Shade: number = math.round(Level * Shades)
        local Key: number = Hue * 100 + Shade
        if Shown[Index] ~= Key then
            Shown[Index] = Key
            Parts[Index].Color = Palettes[Hue][Shade]
        end
    end
end

function Bulbs.Start(Context: Types.Context, Folder: Instance): ()
    local Groups: {Group}, Colors: {[number]: Color3}, Turn: number = Load(Folder), NewPalette(Dim, Bright), 0

    Context.Every("Bulbs", Rate, function(_: number, Time: number)
        Turn = Turn % Turns + 1
        for _, v: Group in Groups do
            if not View.Near(v.Cell.Center, v.Cell.Radius, Reach) then
                continue
            end

            if Power > 0 then
                DrawDance(v, Turn % DanceTurns + 1)
            else
                Draw(v, Colors, Turn, Time)
            end
        end
    end)
end

return Bulbs