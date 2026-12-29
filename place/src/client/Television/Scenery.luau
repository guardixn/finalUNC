--!strict
local Kit = require(script.Parent.Kit)
local Rig = require(script.Parent.Rig)

local View: number = 30
local Slack: number = 0.165
local Wood: Color3 = Color3.fromRGB(112, 70, 42)
local DarkWood: Color3 = Color3.fromRGB(66, 40, 26)
local Snow: Color3 = Color3.fromRGB(226, 234, 248)

local Scenery = {}

local function Block(Parent: Instance, Size: Vector3, CF: CFrame, Color: Color3, Material: Enum.Material?): Part
    local Object: Part = Instance.new("Part")
    Object.Anchored = true
    Object.Size = Size
    Object.CFrame = CF
    Object.Color = Color
    Object.Material = Material or Enum.Material.SmoothPlastic
    Object.Parent = Parent

    return Object
end

local function Disc(Parent: Instance, Height: number, Width: number, Position: Vector3, Color: Color3): Part
    local Object: Part =
        Block(Parent, Vector3.new(Height, Width, Width), CFrame.new(Position) * CFrame.Angles(0, 0, math.pi / 2), Color)
    Object.Shape = Enum.PartType.Cylinder

    return Object
end

local function Mound(Parent: Instance, Size: Vector3, Position: Vector3, Color: Color3): ()
    local Object: Part = Block(Parent, Size, CFrame.new(Position), Color)
    local Shape: SpecialMesh = Instance.new("SpecialMesh")
    Shape.MeshType = Enum.MeshType.Sphere
    Shape.Parent = Object
end

local function Prop(Parent: Instance?, Store: Instance, Name: string, CF: CFrame, Scale: number): Model
    local Object: Model = (Store:FindFirstChild(Name) :: Model):Clone()
    Object:ScaleTo(Scale)
    Object:PivotTo(CF)
    Object.Parent = Parent

    return Object
end

function Scenery.View(
    Parent: Instance,
    Layer: number,
    Ambient: Color3,
    Light: Color3,
    Direction: Vector3
): (ViewportFrame, WorldModel, Camera)
    local Window: ViewportFrame = Kit.Make(Instance.new("ViewportFrame"), Parent, {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Ambient = Ambient,
        LightColor = Light,
        LightDirection = Direction,
        ZIndex = Layer
    })
    local Camera: Camera = Kit.Make(Instance.new("Camera"), Window, {FieldOfView = View})
    Window.CurrentCamera = Camera

    return Window, Kit.Make(Instance.new("WorldModel"), Window, {}), Camera
end

function Scenery.Aim(Camera: Camera, Target: Vector3, Height: number, Side: number, Rise: number, Covered: number): ()
    local Distance: number = Height / 2 / math.tan(math.rad(View / 2))
    local Center: Vector3 = Target - Vector3.new(0, Height * Slack * Covered, 0)

    Camera.CFrame = CFrame.lookAt(Center + Vector3.new(Side, Rise, -Distance), Center)
end

function Scenery.Sky(Parent: Instance, Layer: number): Frame
    local Sky: Frame = Kit.Make(Instance.new("Frame"), Parent, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Kit.Colors.White,
        ZIndex = Layer
    })
    Kit.Make(Instance.new("UIGradient"), Sky, {
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 24, 66)),
            ColorSequenceKeypoint.new(0.36, Color3.fromRGB(58, 66, 138)),
            ColorSequenceKeypoint.new(0.58, Color3.fromRGB(196, 128, 150)),
            ColorSequenceKeypoint.new(0.7, Color3.fromRGB(246, 176, 126)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 160, 206))
        })
    })

    local Dice: Random = Random.new(5)
    for _ = 1, 26 do
        local Star: ImageLabel = Kit.Disc(Sky, Dice:NextNumber(2, 5), Kit.Colors.White, Dice:NextNumber(0.1, 0.6))
        Star.Position = UDim2.fromScale(Dice:NextNumber(), Dice:NextNumber(0, 0.34))
    end

    return Sky
end

local function AddHills(World: Instance): ()
    for Index = 0, 4 do
        Mound(
            World,
            Vector3.new(90, 14, 40),
            Vector3.new(Index * 40 - 80, -4.5 + Index % 2, 74 - Index % 2 * 12),
            Color3.fromRGB(176, 190, 226)
        )
        Mound(
            World,
            Vector3.new(70, 9, 34),
            Vector3.new(Index * 34 - 68, -4.4, 34 + Index % 2 * 9),
            Color3.fromRGB(196, 210, 240)
        )
        Mound(World, Vector3.new(60, 7, 30), Vector3.new(Index * 32 - 64, -4 - Index % 2, 6), Snow)
    end
end

local function AddTrees(World: Instance, Store: Instance, Dice: Random): ()
    for Index = 1, 26 do
        local Depth: number = Dice:NextNumber(26, 72)
        local X: number = Dice:NextNumber(-1, 1) * (18 + Depth * 0.7)
        local Size: number = Dice:NextNumber(1.7, 2.7)
        local Place: CFrame = CFrame.new(X, Size * 2 + Depth * 0.02 - 0.6, Depth)
        Prop(World, Store, `Pine{Index % 3 + 1}`, Place * CFrame.Angles(0, Dice:NextNumber(0, 6), 0), Size)
    end
end

function Scenery.Village(World: Instance, Camera: Camera, Store: Instance, Seed: number, Close: number): ()
    local Dice: Random = Random.new(Seed)
    Camera.CFrame = CFrame.lookAt(Vector3.new(0, 7, -40), Vector3.new(0, 8.5, 20))

    for Index = 0, 2 do
        local Place: CFrame = CFrame.new(Index * 52 - 52, 9 + Dice:NextNumber(0, 5), 120 + Index % 2 * 14)
        local Turn: CFrame = CFrame.Angles(0, Dice:NextNumber(-0.3, 0.3), 0)
        Prop(World, Store, "Mountain", Place * Turn, Dice:NextNumber(5, 6.2))
    end

    AddHills(World)
    AddTrees(World, Store, Dice)
    for Index: number, X: number in {-17, -7.5, 6.5, 16} do
        local Turn: CFrame = CFrame.Angles(0, Dice:NextNumber(-0.5, 0.5), 0)
        Prop(World, Store, "House", CFrame.new(X, 2.3, 22 + Index % 2 * 8) * Turn, 1.35)
    end

    for Index = 1, Close do
        local Side: number = Index % 2 * 2 - 1
        Prop(World, Store, `Pine{Index % 3 + 1}`, CFrame.new(Side * (13 + Index * 2.4), 5.4, 2 + Index * 3), 3)
    end
end

function Scenery.Studio(World: Instance, Store: Instance): ()
    local Neon: Color3 = Color3.fromRGB(196, 98, 34)
    for _, Side: number in {-1, 0, 1} do
        local Turn: CFrame = CFrame.new(Side * 5.6, 0, math.abs(Side) * 0.75) * CFrame.Angles(0, Side * -0.3, 0)
        Block(World, Vector3.new(5.9, 0.24, 2.6), Turn * CFrame.new(0, -1.42, -2.3), Wood, Enum.Material.Wood)
        Block(World, Vector3.new(5.9, 0.08, 0.06), Turn * CFrame.new(0, -1.6, -3.56), Neon, Enum.Material.Neon)
        Block(World, Vector3.new(5.8, 3, 0.3), Turn * CFrame.new(0, -3.1, -3.3), Kit.Colors.Navy)
        Block(World, Vector3.new(5.8, 0.3, 0.06), Turn * CFrame.new(0, -2.7, -3.48), Kit.Colors.Ice)
    end

    for _, X: number in {-14.4, -7.2, 7.2, 14.4} do
        Block(World, Vector3.new(0.7, 14, 0.7), CFrame.new(X, 2, 8), DarkWood, Enum.Material.Wood)
        Block(World, Vector3.new(0.1, 12, 0.1), CFrame.new(X + 0.36, 2, 7.6), Neon, Enum.Material.Neon)
    end

    Block(World, Vector3.new(34, 0.8, 0.9), CFrame.new(0, 7, 8), DarkWood, Enum.Material.Wood)
    Block(World, Vector3.new(34, 0.12, 0.1), CFrame.new(0, 6.5, 7.5), Neon, Enum.Material.Neon)
    Block(World, Vector3.new(34, 0.4, 1.6), CFrame.new(0, -0.9, 7.6), Wood, Enum.Material.Wood)
    Block(World, Vector3.new(34, 4, 0.6), CFrame.new(0, -3.1, 8), Color3.fromRGB(34, 58, 52), Enum.Material.Wood)

    Prop(World, Store, "Mug", CFrame.new(-2.35, -0.86, -2.5) * CFrame.Angles(0, 0.7, 0), 0.24)
    Prop(World, Store, "Globe", CFrame.new(4.6, 0.2, 7.4), 0.46)
    Prop(World, Store, "Pine1", CFrame.new(-5.2, 0.62, 7.4), 0.66)
    Prop(World, Store, "Gingerbread", CFrame.new(10.6, 0.1, 7.4) * CFrame.Angles(0, -0.4, 0), 0.5)
    for Index = 0, 2 do
        local Turn: CFrame = CFrame.new(1.9, -1.28 + Index * 0.03, -2.6) * CFrame.Angles(0, 0.2 + Index * 0.13, 0)
        Block(World, Vector3.new(1.2, 0.03, 0.9), Turn, Color3.fromRGB(240, 238, 230))
    end
end

function Scenery.Podium(World: Instance, Store: Instance, Tint: Color3): Part
    local Stand: Model = Instance.new("Model")
    local Base: Part = Disc(Stand, 0.5, 6.6, Vector3.new(0, -2.62, 0), Tint)
    Rig.Add(Stand)
    Stand.Parent = World

    Disc(World, 0.34, 6, Vector3.new(0, -2.2, 0), Snow)
    for Index = 1, 7 do
        local Angle: number = Index * 0.9
        Mound(World, Vector3.new(1.5, 0.5, 1.3), Vector3.new(math.cos(Angle) * 2.5, -2.06, math.sin(Angle) * 2.5), Snow)
    end

    Prop(World, Store, "Pine1", CFrame.new(2.5, -0.9, 1.5), 0.62)
    Prop(World, Store, "Pine2", CFrame.new(-2.6, -1.15, 1.2), 0.5)

    return Base
end

Scenery.Prop = Prop
Scenery.Block = Block

return Scenery