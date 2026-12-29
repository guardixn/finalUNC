--!strict
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Scenery = require(script.Parent.Parent.Scenery)

type Bulb = {
    Object: ImageLabel,
    Phase: number
}

local Plank: number = 120
local BulbCount: number = 13
local Paper: Color3 = Color3.fromRGB(246, 234, 208)
local Seal: Color3 = Color3.fromRGB(188, 48, 50)
local Glows: {Color3} = {Color3.fromRGB(255, 206, 120), Color3.fromRGB(240, 104, 84), Color3.fromRGB(150, 214, 150)}
local Spots: {{number}} = {
    {70, 190, -6},
    {250, 330, 5},
    {60, 420, 3},
    {1010, 170, 4},
    {1210, 250, -5},
    {1030, 380, -3},
    {1220, 440, 6}
}

local function AddLetter(Back: Instance, X: number, Y: number, Lean: number): ()
    local Letter: Frame = Kit.Frame(Back, X, Y, 158, 104, Paper, 3)
    Letter.Rotation = Lean
    Kit.Round(Letter, 6)
    for _, Side: number in {-1, 1} do
        local Fold: Frame = Kit.Frame(Letter, 79 + Side * 38, 31, 92, 4, Color3.fromRGB(206, 186, 150), 2)
        Fold.AnchorPoint = Vector2.new(0.5, 0.5)
        Fold.Rotation = Side * -36
    end

    local Wax: Frame = Kit.Frame(Letter, 65, 46, 28, 28, Seal, 3)
    Kit.Round(Wax, 14)
end

local function AddBulbs(Back: Instance): {Bulb}
    local Bulbs: {Bulb} = {}
    for Index = 1, BulbCount do
        local Share: number = (Index - 0.5) / BulbCount
        local Y: number = 44 + math.abs(math.sin(Share * math.pi * 3)) * 60
        local Color: Color3 = Glows[Index % #Glows + 1]
        local Halo: ImageLabel = Kit.Disc(Back, 86, Color, 0.8, 4)
        Halo.AnchorPoint = Vector2.new(0.5, 0.5)
        Halo.Position = UDim2.fromOffset(Share * Kit.Width, Y)
        local Object: ImageLabel = Kit.Disc(Back, 32, Color, 0, 5)
        Object.AnchorPoint = Vector2.new(0.5, 0.5)
        Object.Position = Halo.Position
        table.insert(Bulbs, {Object = Halo, Phase = Index * 1.7})
    end

    return Bulbs
end

local function Paint(Back: Frame): Parts.Animate?
    Parts.Wall(Back, Color3.fromRGB(46, 98, 66), Color3.fromRGB(20, 48, 38))
    for X = Plank, Kit.Width, Plank do
        Kit.Frame(Back, X, 0, 5, Kit.Height, Color3.new(), 2).BackgroundTransparency = 0.7
    end

    for _, v: {number} in Spots do
        AddLetter(Back, v[1], v[2], v[3])
    end

    Kit.Glow(Back, 720, 260, 560, Kit.Colors.Amber, 0.36, 2)
    local Bulbs: {Bulb} = AddBulbs(Back)

    return function(Time: number)
        for _, v: Bulb in Bulbs do
            local Dim: number = math.round((0.82 + math.sin(Time * 1.4 + v.Phase) * 0.1) * 40) / 40
            if v.Object.ImageTransparency ~= Dim then
                v.Object.ImageTransparency = Dim
            end
        end
    end
end

local function Furnish(Room: Instance, Store: Instance): ()
    Parts.Counter(Room, Color3.fromRGB(128, 82, 50), Color3.fromRGB(134, 40, 40), Color3.fromRGB(222, 178, 92))
    Scenery.Prop(Room, Store, "Letters", CFrame.new(3.4, -0.36, -2.1) * CFrame.Angles(0, -0.35, 0), 0.5)
    Scenery.Prop(Room, Store, "Mug", CFrame.new(-3, -0.86, -2.5) * CFrame.Angles(0, 0.5, 0), 0.24)
    for Index = 0, 3 do
        local Turn: CFrame = CFrame.new(-1.3 - Index * 0.12, -1.27 + Index * 0.03, -2.9)
            * CFrame.Angles(0, 0.2 + Index * 0.22, 0)
        Scenery.Block(Room, Vector3.new(1.1, 0.03, 0.7), Turn, Paper)
    end
end

return {
    Accent = Color3.fromRGB(176, 50, 50),
    Dark = Color3.fromRGB(20, 66, 44),
    Eye = 1.05,
    Zoom = 1,
    Lift = 0.5,
    Paint = Paint,
    Furnish = Furnish
} :: Parts.Look