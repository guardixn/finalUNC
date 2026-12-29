--!strict
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Scenery = require(script.Parent.Parent.Scenery)

local Wood: Color3 = Color3.fromRGB(124, 84, 54)
local Hole: Color3 = Color3.fromRGB(44, 30, 26)
local Red: Color3, Blue: Color3 = Color3.fromRGB(188, 66, 60), Color3.fromRGB(70, 112, 164)
local Green: Color3, Gold: Color3 = Color3.fromRGB(84, 138, 92), Color3.fromRGB(222, 172, 80)
local Columns: number, Rows: number = 7, 3
local Wide: number, Tall: number = 206, 178
local Things: {{Parts.Shape}} = {
    {
        {X = 40, Y = 60, Width = 90, Height = 62, Round = 20, Color = Red},
        {X = 24, Y = 108, Width = 122, Height = 18, Round = 9, Color = Red}
    },
    {
        {X = 52, Y = 46, Width = 78, Height = 78, Round = 39, Color = Gold},
        {X = 52, Y = 78, Width = 78, Height = 14, Round = 4, Color = Blue}
    },
    {
        {X = 60, Y = 34, Width = 40, Height = 74, Round = 10, Color = Green},
        {X = 60, Y = 92, Width = 84, Height = 34, Round = 14, Color = Green}
    },
    {
        {X = 34, Y = 74, Width = 44, Height = 44, Round = 22, Color = Gold},
        {X = 72, Y = 90, Width = 76, Height = 12, Round = 4, Color = Gold},
        {X = 126, Y = 98, Width = 12, Height = 22, Round = 3, Color = Gold}
    },
    {
        {X = 30, Y = 66, Width = 112, Height = 60, Round = 8, Color = Blue},
        {X = 62, Y = 48, Width = 48, Height = 24, Round = 12, Color = Blue},
        {X = 78, Y = 86, Width = 16, Height = 16, Round = 8, Color = Gold}
    },
    {
        {X = 36, Y = 44, Width = 30, Height = 82, Round = 12, Color = Red},
        {X = 78, Y = 44, Width = 30, Height = 82, Round = 12, Color = Green},
        {X = 120, Y = 58, Width = 26, Height = 68, Round = 12, Color = Gold}
    },
    {
        {X = 48, Y = 54, Width = 84, Height = 72, Round = 34, Color = Color3.fromRGB(150, 100, 66)},
        {X = 46, Y = 40, Width = 28, Height = 28, Round = 14, Color = Color3.fromRGB(150, 100, 66)},
        {X = 106, Y = 40, Width = 28, Height = 28, Round = 14, Color = Color3.fromRGB(150, 100, 66)}
    }
}

local function Paint(Back: Frame): Parts.Animate?
    Parts.Wall(Back, Wood, Wood:Lerp(Color3.new(), 0.45))
    local Dice: Random = Random.new(6)
    for Index = 0, Columns * Rows - 1 do
        local X: number, Y: number = 8 + Index % Columns * Wide, 20 + Index // Columns * Tall
        local Box: Frame = Kit.Frame(Back, X, Y, Wide - 22, Tall - 22, Hole, 2)
        Kit.Round(Box, 8)
        Kit.Frame(Box, 0, 0, Wide - 22, 26, Color3.new(), 2).BackgroundTransparency = 0.6
        if Dice:NextNumber() < 0.86 then
            Parts.Draw(Box, 6, 26, Things[(Index * 3 + Index // Columns) % #Things + 1], 3)
        end

        local Label: Frame = Kit.Frame(Back, X + 62, Y + Tall - 34, 60, 26, Color3.fromRGB(240, 226, 196), 4)
        Label.Rotation = Dice:NextNumber(-4, 4)
        Kit.Round(Label, 4)
        Kit.Frame(Label, 12, 11, 36, 4, Hole, 2)
    end

    Kit.Glow(Back, 720, 210, 620, Kit.Colors.Amber, 0.34, 5)

    return nil
end

local function Furnish(Room: Instance, Store: Instance): ()
    Parts.Counter(Room, Color3.fromRGB(150, 102, 64), Color3.fromRGB(92, 60, 40), Color3.fromRGB(222, 172, 80))
    Scenery.Prop(Room, Store, "Chest", CFrame.new(3.3, -0.5, -2.2) * CFrame.Angles(0, -0.35, 0), 0.5)
    Scenery.Prop(Room, Store, "Bell", CFrame.new(-2.9, -0.86, -2.6) * CFrame.Angles(0, 0.3, 0), 0.26)
end

return {
    Accent = Color3.fromRGB(176, 112, 48),
    Dark = Color3.fromRGB(62, 40, 28),
    Eye = 0.72,
    Zoom = 0.86,
    Lift = 0.55,
    Paint = Paint,
    Furnish = Furnish
} :: Parts.Look