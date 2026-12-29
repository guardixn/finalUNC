--!strict
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Scenery = require(script.Parent.Parent.Scenery)

local Grid: number = 90
local Letters: Font = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Bold)
local Shades: {Color3} = {
    Color3.fromRGB(110, 220, 200),
    Color3.fromRGB(255, 190, 96),
    Color3.fromRGB(140, 170, 255),
    Color3.fromRGB(236, 130, 160)
}
local Dots: {Color3} = {Color3.fromRGB(236, 92, 84), Color3.fromRGB(246, 190, 80), Color3.fromRGB(110, 200, 120)}

local function AddGrid(Back: Instance): ()
    for X = Grid, Kit.Width, Grid do
        Kit.Frame(Back, X, 0, 2, Kit.Height, Kit.Colors.Ice, 2).BackgroundTransparency = 0.92
    end

    for Y = Grid, Kit.Height, Grid do
        Kit.Frame(Back, 0, Y, Kit.Width, 2, Kit.Colors.Ice, 2).BackgroundTransparency = 0.92
    end
end

local function AddCode(Back: Instance, X: number, Y: number, Seed: number): Frame
    local Panel: Frame = Kit.Frame(Back, X, Y, 420, 400, Color3.fromRGB(10, 22, 38), 3)
    Kit.Round(Panel, 18)
    Kit.Make(Instance.new("UIStroke"), Panel, {Color = Shades[1], Thickness = 3, Transparency = 0.55})
    for Index: number, v: Color3 in Dots do
        Kit.Disc(Panel, 18, v, 0, 2).Position = UDim2.fromOffset(-4 + Index * 26, 20)
    end

    local Dice: Random = Random.new(Seed)
    for Row = 1, 9 do
        local Left: number = 24 + (Row % 4) * 26
        for _ = 1, Dice:NextInteger(1, 3) do
            local Width: number = Dice:NextInteger(36, 110)
            Kit.Round(Kit.Frame(Panel, Left, 26 + Row * 36, Width, 13, Shades[Dice:NextInteger(1, #Shades)], 2), 6)
            Left += Width + 14
        end
    end

    return Kit.Frame(Panel, 24, 372, 18, 16, Shades[1], 2)
end

local function Paint(Back: Frame): Parts.Animate?
    Parts.Wall(Back, Color3.fromRGB(10, 26, 48), Color3.fromRGB(16, 66, 78))
    AddGrid(Back)
    Kit.Glow(Back, 720, 300, 520, Color3.fromRGB(70, 200, 190), 0.4, 2)

    local Cursors: {Frame} = {AddCode(Back, 40, 118, 3), AddCode(Back, 980, 118, 8)}
    for Index: number, v: string in {"{", "}"} do
        local Sign: TextLabel = Kit.Text(Back, Index * 480 - 240, 110, 240, 400, 100, Letters, Kit.Colors.Ice, 2)
        Sign.TextXAlignment = Enum.TextXAlignment.Center
        Sign.TextTransparency = 0.75
        Sign.Text = v
        Kit.Make(Instance.new("UIScale"), Sign, {Scale = 3})
    end

    return function(Time: number)
        for Index: number, v: Frame in Cursors do
            Kit.Show(v, (Time + Index * 0.4) % 1.2 < 0.7)
        end
    end
end

local function Furnish(Room: Instance, Store: Instance): ()
    Parts.Counter(Room, Color3.fromRGB(196, 206, 214), Color3.fromRGB(24, 52, 66), Shades[1])
    Scenery.Prop(Room, Store, "Computer", CFrame.new(3.5, -0.42, -2.2) * CFrame.Angles(0, -0.45, 0), 0.5)
    Scenery.Prop(Room, Store, "Duck", CFrame.new(-3, -0.72, -2.5) * CFrame.Angles(0, 0.4, 0), 0.34)
end

return {
    Accent = Color3.fromRGB(30, 150, 140),
    Dark = Color3.fromRGB(12, 40, 58),
    Eye = 0.75,
    Zoom = 0.96,
    Lift = 0.7,
    Paint = Paint,
    Furnish = Furnish
} :: Parts.Look