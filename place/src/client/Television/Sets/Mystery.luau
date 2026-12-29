--!strict
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Scenery = require(script.Parent.Parent.Scenery)

local Pale: Color3 = Color3.fromRGB(150, 180, 236)
local Bar: Color3 = Color3.fromRGB(14, 15, 26)

local function AddWindow(Back: Instance): Kit.Snowfall
    local Window: Frame = Kit.Frame(Back, 90, 70, 330, 400, Kit.Colors.White, 2)
    Window.ClipsDescendants = true
    Kit.Shade(Window, Color3.fromRGB(26, 40, 88), Color3.fromRGB(96, 116, 172), 90)
    Kit.Disc(Window, 104, Color3.fromRGB(236, 238, 226), 0, 2).Position = UDim2.fromOffset(180, 50)
    for Index = 0, 5 do
        local Height: number = 70 + Index * 37 % 90
        Kit.Frame(Window, Index * 58 - 10, 400 - Height, 52, Height, Bar:Lerp(Pale, 0.1), 2)
        Kit.Frame(Window, Index * 58 + 8, 420 - Height, 9, 12, Kit.Colors.Amber, 3)
    end

    local Snow: Kit.Snowfall = Kit.Snowfall(Window, 330, 400, 14, 9, 4)
    for Y = 30, 400, 46 do
        Kit.Frame(Window, 0, Y, 330, 15, Bar, 5)
    end

    Kit.Make(Instance.new("UIStroke"), Window, {Color = Bar, Thickness = 14})

    return Snow
end

local function AddStripes(Back: Instance): ()
    for Index = 0, 7 do
        local Stripe: Frame = Kit.Frame(Back, 1010, 120 + Index * 52, 620, 24, Pale, 2)
        Stripe.AnchorPoint = Vector2.new(0.5, 0.5)
        Stripe.Rotation = -14
        Kit.Make(Instance.new("UIGradient"), Stripe, {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.3, 0.8),
                NumberSequenceKeypoint.new(0.7, 0.8),
                NumberSequenceKeypoint.new(1, 1)
            })
        })
    end
end

local function Paint(Back: Frame): Parts.Animate?
    Parts.Wall(Back, Color3.fromRGB(34, 40, 66), Color3.fromRGB(12, 13, 26))
    local Snow: Kit.Snowfall = AddWindow(Back)
    AddStripes(Back)
    Kit.Glow(Back, 1130, 430, 420, Kit.Colors.Amber, 0.5, 3)

    return function(Time: number)
        Snow(Time * 0.6)
    end
end

local function Furnish(Room: Instance, Store: Instance): ()
    local Iron: Color3, Glow: Color3 = Color3.fromRGB(38, 62, 58), Color3.fromRGB(255, 214, 140)
    Parts.Counter(Room, Color3.fromRGB(74, 48, 38), Color3.fromRGB(40, 28, 30), Color3.fromRGB(150, 112, 62))
    Scenery.Block(Room, Vector3.new(0.9, 0.12, 0.9), CFrame.new(-3.5, -1.22, -2.2), Iron)
    Scenery.Block(Room, Vector3.new(0.12, 1.7, 0.12), CFrame.new(-3.6, -0.4, -2.1) * CFrame.Angles(0, 0, 0.12), Iron)
    Scenery.Block(Room, Vector3.new(1.5, 0.36, 0.9), CFrame.new(-3.3, 0.5, -2.3) * CFrame.Angles(0, 0, 0.16), Iron)
    Scenery.Block(
        Room,
        Vector3.new(1.2, 0.06, 0.7),
        CFrame.new(-3.27, 0.3, -2.3) * CFrame.Angles(0, 0, 0.16),
        Glow,
        Enum.Material.Neon
    )
    Scenery.Prop(Room, Store, "Magnifier", CFrame.new(3.4, -0.56, -2.4) * CFrame.Angles(0, -0.3, 0), 0.42)
    for Index = 0, 2 do
        local Turn: CFrame = CFrame.new(1.4 - Index * 0.2, -1.26 + Index * 0.03, -2.8)
            * CFrame.Angles(0, Index * 0.3 - 0.2, 0)
        Scenery.Block(Room, Vector3.new(1.2, 0.03, 0.9), Turn, Color3.fromRGB(226, 214, 188))
    end
end

return {
    Accent = Color3.fromRGB(150, 112, 62),
    Dark = Color3.fromRGB(20, 22, 40),
    Eye = 0.72,
    Zoom = 0.84,
    Lift = 0.45,
    Paint = Paint,
    Furnish = Furnish
} :: Parts.Look