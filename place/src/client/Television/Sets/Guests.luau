--!strict
local Kit = require(script.Parent.Parent.Kit)
local Parts = require(script.Parent.Parts)
local Scenery = require(script.Parent.Parent.Scenery)

local Fold: number = 96
local Velvet: Color3, Shadow: Color3 = Color3.fromRGB(148, 40, 52), Color3.fromRGB(62, 14, 26)
local Gold: Color3 = Color3.fromRGB(224, 176, 88)
local Sofa: Color3 = Color3.fromRGB(58, 98, 84)

local function AddCurtain(Back: Instance): ()
    for X = 0, Kit.Width, Fold do
        local Strip: Frame = Kit.Frame(Back, X, 0, Fold + 2, Kit.Height, Kit.Colors.White, 1)
        Kit.Make(Instance.new("UIGradient"), Strip, {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Shadow),
                ColorSequenceKeypoint.new(0.45, Velvet),
                ColorSequenceKeypoint.new(1, Shadow)
            })
        })
    end

    for X = -40, Kit.Width, 185 do
        local Swag: Frame = Kit.Frame(Back, X, -120, 220, 200, Velvet:Lerp(Shadow, 0.25), 3)
        Kit.Round(Swag, 100)
        Kit.Make(Instance.new("UIStroke"), Swag, {Color = Gold, Thickness = 7})
    end
end

local function AddCylinder(Room: Instance, Length: number, Width: number, CF: CFrame): ()
    Scenery.Block(Room, Vector3.new(Length, Width, Width), CF, Sofa:Lerp(Kit.Colors.White, 0.06)).Shape =
        Enum.PartType.Cylinder
end

local function Paint(Back: Frame): Parts.Animate?
    AddCurtain(Back)
    Kit.Glow(Back, 250, 330, 420, Kit.Colors.Amber, 0.42, 4)
    Kit.Glow(Back, Kit.Width - 250, 330, 420, Kit.Colors.Amber, 0.42, 4)

    return nil
end

local function Furnish(Room: Instance, Store: Instance): ()
    Scenery.Block(Room, Vector3.new(11.4, 1.5, 3.4), CFrame.new(0, -3, 0.2), Sofa)
    Scenery.Block(Room, Vector3.new(11.4, 3.6, 0.9), CFrame.new(0, -1.3, 1.9), Sofa:Lerp(Color3.new(), 0.12))
    AddCylinder(Room, 11.4, 1.3, CFrame.new(0, 0.5, 1.9))
    for _, Side: number in {-1, 1} do
        Scenery.Block(Room, Vector3.new(1, 2.6, 3.8), CFrame.new(Side * 6, -2.4, 0), Sofa:Lerp(Color3.new(), 0.12))
        AddCylinder(Room, 3.9, 1.4, CFrame.new(Side * 6, -1.1, 0) * CFrame.Angles(0, math.pi / 2, 0))
        Scenery.Block(
            Room,
            Vector3.new(5.1, 0.7, 3),
            CFrame.new(Side * 2.65, -2.1, 0),
            Sofa:Lerp(Kit.Colors.White, 0.1)
        )
    end

    Scenery.Block(
        Room,
        Vector3.new(7, 0.22, 1.8),
        CFrame.new(0, -2.4, -3.6),
        Color3.fromRGB(116, 72, 44),
        Enum.Material.Wood
    )
    Scenery.Block(Room, Vector3.new(6.4, 1.4, 0.2), CFrame.new(0, -3.2, -3.6), Color3.fromRGB(70, 42, 30))
    Scenery.Prop(Room, Store, "Mug", CFrame.new(1.6, -1.84, -3.6) * CFrame.Angles(0, 0.6, 0), 0.24)
    Scenery.Prop(Room, Store, "CookieJar", CFrame.new(-0.6, -1.68, -3.5), 0.3)
end

return {
    Accent = Color3.fromRGB(196, 140, 58),
    Dark = Color3.fromRGB(86, 18, 34),
    Eye = 0.9,
    Zoom = 1,
    Lift = 0,
    Paint = Paint,
    Furnish = Furnish
} :: Parts.Look