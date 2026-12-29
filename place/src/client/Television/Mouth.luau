--!strict
local Faces = require(script.Parent.Faces)
local Rig = require(script.Parent.Rig)

type Shape = {
    Lip: Part,
    Tongue: Part,
    LipOffset: CFrame,
    TongueOffset: CFrame,
    Height: number
}
export type Mouth = {
    Shapes: {Shape},
    Beak: Part?,
    BeakPlace: CFrame,
    Shown: number
}

local OpenSteps: number = 6
local LeastOpen: number = 0.09
local LipColor: Color3 = Color3.fromRGB(66, 18, 22)
local TongueColor: Color3 = Color3.fromRGB(214, 92, 96)
local Openness: {[string]: number} = {
    a = 1,
    e = 0.6,
    i = 0.45,
    o = 0.9,
    u = 0.55,
    y = 0.4,
    r = 0.35,
    l = 0.35,
    w = 0.4,
    m = 0,
    b = 0,
    p = 0,
    f = 0.12,
    v = 0.12,
    [" "] = 0.08,
    ["."] = 0,
    [","] = 0,
    ["?"] = 0,
    ["!"] = 0
}
local Rounded: {[string]: boolean} = {o = true, u = true, w = true}

local Mouth = {}

function Mouth.Ellipsoid(Parent: Instance, Size: Vector3, Color: Color3): Part
    local Object: Part = Instance.new("Part")
    Object.Anchored = true
    Object.Size = Size
    Object.Color = Color
    Object.CFrame = Rig.Away
    Object.Material = Enum.Material.SmoothPlastic

    local Shape: SpecialMesh = Instance.new("SpecialMesh")
    Shape.MeshType = Enum.MeshType.Sphere
    Shape.Parent = Object

    Object.Parent = Parent

    return Object
end

local function AddShape(Model: Model, Face: Faces.Face, Open: number, Round: number): Shape
    local Full: Vector3 = Face.MouthSize
    local Height: number = math.max(Full.Y * Open, 0.02)
    local Width: number = Full.X * (1 - Round * 0.34) * (0.7 + Open * 0.3)
    local Center: CFrame = CFrame.new(Face.Mouth)
        * CFrame.Angles(math.atan(Face.Slope), 0, 0)
        * CFrame.new(0, -Height * 0.5, Full.Z * 0.24)

    return {
        Lip = Mouth.Ellipsoid(Model, Vector3.new(Width, Height, Full.Z), LipColor),
        Tongue = Mouth.Ellipsoid(Model, Vector3.new(Width * 0.62, Height * 0.46, Full.Z * 0.9), TongueColor),
        LipOffset = Center,
        TongueOffset = Center * CFrame.new(0, -Height * 0.22, -Full.Z * 0.09),
        Height = Height
    }
end

function Mouth.New(Model: Model, Face: Faces.Face): Mouth
    local Shapes: {Shape} = {}
    for Round = 0, 1 do
        for Step = 1, OpenSteps do
            table.insert(Shapes, AddShape(Model, Face, LeastOpen + (1 - LeastOpen) * Step / OpenSteps, Round))
        end
    end

    return {
        Shapes = Shapes,
        Beak = Face.Beak and Mouth.Ellipsoid(Model, Vector3.new(0.62, 0.17, 0.62), Face.Beak) or nil,
        BeakPlace = CFrame.new(Face.Mouth) * CFrame.new(0, -0.03, 0.16),
        Shown = 0
    }
end

function Mouth.Pose(Self: Mouth, Head: CFrame, Open: number, Round: number): ()
    local Step: number = math.clamp(math.round((Open - LeastOpen) / (1 - LeastOpen) * OpenSteps), 1, OpenSteps)
    local Next: number = Open > LeastOpen and (Round > 0.5 and OpenSteps or 0) + Step or 0
    if Self.Shown ~= Next and Self.Shown > 0 then
        Self.Shapes[Self.Shown].Lip.CFrame, Self.Shapes[Self.Shown].Tongue.CFrame = Rig.Away, Rig.Away
    end

    if Self.Beak and (Next > 0 or Self.Shown > 0) then
        local Drop: number = Next > 0 and Self.Shapes[Next].Height * 0.8 or 0
        Self.Beak.CFrame = Next > 0
                and Head * Self.BeakPlace * CFrame.new(0, -Drop, 0) * CFrame.Angles(-Open * 0.3, 0, 0)
            or Rig.Away
    end

    Self.Shown = Next
    if Next > 0 then
        local Shape: Shape = Self.Shapes[Next]
        Shape.Lip.CFrame = Head * Shape.LipOffset
        Shape.Tongue.CFrame = Head * Shape.TongueOffset
    end
end

function Mouth.Listen(Text: string, Progress: number): (number, number)
    if Progress <= 0 or Progress >= 1 then
        return 0, 0
    end

    local Place: number = math.floor(Progress * #Text) + 1
    local Letter: string = string.lower(string.sub(Text, Place, Place))

    return Openness[Letter] or 0.25, Rounded[Letter] and 1 or 0
end

return Mouth