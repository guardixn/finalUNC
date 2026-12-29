--!strict
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Scenery = require(script.Parent.Parent.Scenery)

local Coats: {Color3} = {
    Color3.fromRGB(196, 70, 64),
    Color3.fromRGB(58, 94, 158),
    Color3.fromRGB(214, 164, 70),
    Color3.fromRGB(66, 128, 92),
    Color3.fromRGB(150, 92, 140)
}
local Skins: {Color3} = {Color3.fromRGB(232, 182, 146), Color3.fromRGB(168, 116, 84), Color3.fromRGB(230, 236, 246)}

local function AddFan(Row: Instance, X: number, Dice: Random, Dim: number): ()
    local Coat: Color3 = Coats[Dice:NextInteger(1, #Coats)]:Lerp(Color3.new(), Dim)
    local Skin: Color3 = Skins[Dice:NextInteger(1, #Skins)]:Lerp(Color3.new(), Dim)
    local Y: number = Dice:NextNumber(-10, 10)
    Kit.Round(Kit.Frame(Row, X, Y + 58, 96, 120, Coat, 1), 40)
    Kit.Round(Kit.Frame(Row, X + 16, Y, 64, 68, Skin, 2), 32)
    Kit.Round(Kit.Frame(Row, X + 12, Y - 12, 72, 34, Coat:Lerp(Kit.Colors.White, 0.12), 3), 16)
    Kit.Disc(Row, 22, Kit.Colors.White, 0.1 + Dim * 0.5, 3).Position = UDim2.fromOffset(X + 37, Y - 28)
end

local function AddLamps(Back: Instance, X: number): ()
    local Mast: Frame = Kit.Frame(Back, X, 26, 250, 118, Color3.fromRGB(26, 22, 34), 3)
    Kit.Round(Mast, 12)
    for Index = 0, 7 do
        local Spot: ImageLabel = Kit.Disc(Mast, 48, Color3.fromRGB(255, 246, 220), 0, 2)
        Spot.Position = UDim2.fromOffset(11 + Index % 4 * 60, 8 + Index // 4 * 54)
    end

    Kit.Glow(Back, X + 125, 85, 330, Color3.fromRGB(255, 240, 210), 0.55, 3)
end

local function Paint(Back: Frame): Parts.Animate?
    Parts.Wall(Back, Color3.fromRGB(52, 62, 118), Color3.fromRGB(150, 74, 84))
    local Dice: Random = Random.new(9)
    local Rows: {Frame} = {}
    for Index = 1, 3 do
        Rows[Index] = Kit.Frame(Back, 0, 150 + Index * 92, 0, 0, nil, 2 + Index)
        for Seat = 0, 11 do
            AddFan(Rows[Index], Seat * 124 - 30 + Index % 2 * 60, Dice, 0.62 - Index * 0.17)
        end
    end

    AddLamps(Back, 60)
    AddLamps(Back, Kit.Width - 310)

    return function(Time: number)
        for Index: number, v: Frame in Rows do
            Kit.Move(v, 0, 150 + Index * 92 - math.abs(math.sin(Time * 2.2 + Index * 1.1)) * 12)
        end
    end
end

local function Furnish(Room: Instance, Store: Instance): ()
    Parts.Counter(Room, Color3.fromRGB(236, 238, 242), Color3.fromRGB(166, 40, 44), Kit.Colors.White)
    Scenery.Prop(Room, Store, "Trophy", CFrame.new(3.2, -0.36, -2.2) * CFrame.Angles(0, -0.3, 0), 0.48)
    Scenery.Prop(Room, Store, "Ball", CFrame.new(-3.3, -0.62, -2.4), 0.36)
end

return {
    Accent = Color3.fromRGB(204, 48, 50),
    Dark = Color3.fromRGB(92, 18, 30),
    Eye = 0.7,
    Zoom = 0.94,
    Lift = 0.35,
    Paint = Paint,
    Furnish = Furnish
} :: Parts.Look