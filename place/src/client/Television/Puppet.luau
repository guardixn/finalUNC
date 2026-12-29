type Face = {
    Model: string,
    Neck: Vector3,
    Eyes: {Vector3},
    EyeSize: Vector3,
    Mouth: Vector3,
    MouthSize: Vector3,
    Slope: number,
    Skin: Color3,
    Beak: Color3?,
    Turn: number
}
type Piece = {
    Object: BasePart,
    Offset: CFrame,
    Group: string
}

local Faces: {[string]: Face} = {
    Juniper = {
        Model = "Elf",
        Neck = Vector3.new(0, 0.1, 0.1),
        Eyes = {Vector3.new(-0.42, 0.838, -1.331), Vector3.new(0.419, 0.831, -1.333)},
        EyeSize = Vector3.new(0.34, 0.42, 0.1),
        Mouth = Vector3.new(0.006, 0.4, -1.21),
        MouthSize = Vector3.new(0.34, 0.27, 0.2),
        Slope = 0.6,
        Skin = Color3.fromRGB(240, 156, 134),
        Turn = 0
    },
    Magnus = {
        Model = "Bear",
        Neck = Vector3.new(0, 0.5, 0.1),
        Eyes = {Vector3.new(-0.624, 2.005, -1.3), Vector3.new(0.643, 2.004, -1.307)},
        EyeSize = Vector3.new(0.32, 0.4, 0.12),
        Mouth = Vector3.new(0.006, 1.24, -1.755),
        MouthSize = Vector3.new(0.5, 0.36, 0.26),
        Slope = 0.62,
        Skin = Color3.fromRGB(236, 230, 226),
        Turn = 0
    },
    Pip = {
        Model = "Penguin",
        Neck = Vector3.new(0, -2.2, 0),
        Eyes = {Vector3.new(-0.763, 0.665, -1.64), Vector3.new(0.801, 0.665, -1.644)},
        EyeSize = Vector3.new(0.52, 0.56, 0.12),
        Mouth = Vector3.new(-0.006, 0.15, -1.78),
        MouthSize = Vector3.new(0.6, 0.3, 0.44),
        Slope = 0.1,
        Skin = Color3.fromRGB(240, 232, 230),
        Beak = Color3.fromRGB(222, 84, 34),
        Turn = 0
    },
    Carl = {
        Model = "Snowman",
        Neck = Vector3.new(-0.2, 0.1, -0.1),
        Eyes = {Vector3.new(-0.489, 0.989, -0.797), Vector3.new(0.179, 1.038, -0.76)},
        EyeSize = Vector3.new(0.4, 0.4, 0.14),
        Mouth = Vector3.new(-0.116, 0.62, -0.86),
        MouthSize = Vector3.new(0.4, 0.28, 0.2),
        Slope = 0.15,
        Skin = Color3.fromRGB(238, 238, 244),
        Turn = 0
    }
}
local Dark: Color3 = Color3.fromRGB(66, 18, 22)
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

local Puppet = {}
Puppet.__index = Puppet

local function Ellipsoid(Parent: Instance, Size: Vector3, Color: Color3): Part
    local Object: Part = Instance.new("Part")
    Object.Anchored = true
    Object.Size = Size
    Object.Color = Color
    Object.Material = Enum.Material.SmoothPlastic

    local Shape: SpecialMesh = Instance.new("SpecialMesh")
    Shape.MeshType = Enum.MeshType.Sphere
    Shape.Parent = Object

    Object.Parent = Parent

    return Object
end

function Puppet.new(Name: string, Store: Instance, Parent: Instance): any
    local Face: Face = Faces[Name]
    local Model: Model = Store:FindFirstChild(Face.Model):Clone()
    local Pieces: {Piece} = {}
    for _, v: Instance in Model:GetChildren() do
        if v:IsA("BasePart") then
            table.insert(Pieces, {Object = v, Offset = v.CFrame, Group = v.Name})
        end
    end

    local Lids: {Part}, Lashes: {Part} = {}, {}
    for _, Eye: Vector3 in Face.Eyes do
        local Lid: Part = Ellipsoid(Model, Face.EyeSize, Face.Skin)
        table.insert(Pieces, {Object = Lid, Offset = CFrame.new(Eye), Group = "Head"})
        table.insert(Lids, Lid)

        local Lash: Part = Ellipsoid(
            Model,
            Vector3.new(Face.EyeSize.X * 0.8, Face.EyeSize.Y * 0.13, Face.EyeSize.Z * 1.3),
            Color3.fromRGB(38, 28, 30)
        )
        table.insert(
            Pieces,
            {Object = Lash, Offset = CFrame.new(Eye - Vector3.new(0, Face.EyeSize.Y * 0.12, 0)), Group = "Head"}
        )
        table.insert(Lashes, Lash)
    end

    local Mouth: Part = Ellipsoid(Model, Face.MouthSize, Dark)
    local Tongue: Part = Ellipsoid(Model, Face.MouthSize * 0.5, Color3.fromRGB(214, 92, 96))
    local Beak: Part?
    if Face.Beak then
        Beak = Ellipsoid(Model, Vector3.new(0.62, 0.17, 0.62), Face.Beak)
    end

    Model.Parent = Parent

    return setmetatable({
        Face = Face,
        Model = Model,
        Pieces = Pieces,
        Lids = Lids,
        Lashes = Lashes,
        Mouth = Mouth,
        Tongue = Tongue,
        Beak = Beak,
        Seed = #Name * 13.7,
        Open = 0,
        Round = 0,
        Look = 0,
        Point = 0
    }, Puppet)
end

function Puppet.Listen(Text: string, Progress: number): (number, number)
    if Progress <= 0 or Progress >= 1 then
        return 0, 0
    end

    local Letter: string =
        string.lower(string.sub(Text, math.floor(Progress * #Text) + 1, math.floor(Progress * #Text) + 1))

    return Openness[Letter] or 0.25, Rounded[Letter] and 1 or 0
end

function Puppet.IsBlinking(self: any, Time: number): boolean
    local Beat: number = (Time + self.Seed) / 3.1
    local Cycle: number = math.floor(Beat)
    local Start: number = math.noise(Cycle * 0.77, self.Seed) * 0.4 + 0.5
    local Moment: number = (Beat - Cycle - Start) * 3.1

    return Moment > 0 and Moment < 0.13 or Cycle % 4 == 0 and Moment > 0.26 and Moment < 0.37
end

function Puppet.Pose(
    self: any,
    Root: CFrame,
    Time: number,
    DeltaTime: number,
    Open: number,
    Round: number,
    Look: number,
    Point: number
): ()
    local Face: Face = self.Face
    local Fast: number, Slow: number = 1 - math.exp(-DeltaTime * 26), 1 - math.exp(-DeltaTime * 4)
    self.Open += (Open - self.Open) * Fast
    self.Round += (Round - self.Round) * Fast
    self.Look += (Look - self.Look) * Slow
    self.Point += (Point - self.Point) * Slow

    local Busy: number = Open > 0 and 1 or 0.35
    local Yaw: number = math.noise(Time * 0.42, self.Seed) * 0.34 * Busy + self.Look
    local Pitch: number = math.noise(Time * 0.9, self.Seed + 9) * 0.2 * Busy - self.Open * 0.05
    local Roll: number = math.noise(Time * 0.36, self.Seed + 21) * 0.24 * Busy
    local Breath: number = math.sin(Time * 1.9 + self.Seed) * 0.018
    local Hop: number = math.abs(math.noise(Time * 1.4, self.Seed + 40)) * 0.12 * Busy

    local Body: CFrame = Root * CFrame.new(0, Breath + Hop * 0.4, 0) * CFrame.Angles(0, Yaw * 0.25, Roll * 0.25)
    local Head: CFrame = Body * CFrame.new(Face.Neck) * CFrame.Angles(Pitch, Yaw, Roll) * CFrame.new(-Face.Neck)
    local Groups: {[string]: CFrame} = {
        Body = Body,
        Head = Head
    }

    if Face.Beak then
        local Flap: number = math.noise(Time * 1.6, self.Seed + 3) * 0.7 * Busy
        local Left: Vector3, Right: Vector3 = Vector3.new(-1.02, -0.8, 0), Vector3.new(1.02, -0.8, 0)
        Groups.Body = Head
        Groups.LeftWing = Head
            * CFrame.new(Left)
            * CFrame.Angles(0, 0, -0.15 - math.abs(Flap) - self.Point * 1.5)
            * CFrame.new(-Left)
        Groups.RightWing = Head * CFrame.new(Right) * CFrame.Angles(0, 0, 0.15 + math.abs(Flap)) * CFrame.new(-Right)
    end

    local Blink: boolean = self:IsBlinking(Time)
    for _, v: Part in self.Lids do
        v.Transparency = Blink and 0 or 1
    end

    for _, v: Part in self.Lashes do
        v.Transparency = Blink and 0 or 1
    end

    for _, v: Piece in self.Pieces do
        v.Object.CFrame = Groups[v.Group] * v.Offset
    end

    local Amount: number = self.Open
    local Height: number = math.max(Face.MouthSize.Y * Amount, 0.02)
    local Width: number = Face.MouthSize.X * (1 - self.Round * 0.34) * (0.7 + Amount * 0.3)
    local Shown: number = Amount > 0.09 and 0 or 1
    local Lean: CFrame = CFrame.Angles(math.atan(Face.Slope), 0, 0)
    local Center: CFrame = CFrame.new(Face.Mouth) * Lean * CFrame.new(0, -Height * 0.5, Face.MouthSize.Z * 0.24)

    self.Mouth.Size = Vector3.new(Width, Height, Face.MouthSize.Z)
    self.Mouth.CFrame = Head * Center
    self.Mouth.Transparency = Shown
    self.Tongue.Size = Vector3.new(Width * 0.62, Height * 0.46, Face.MouthSize.Z * 0.9)
    self.Tongue.CFrame = Head * Center * CFrame.new(0, -Height * 0.22, -Face.MouthSize.Z * 0.09)
    self.Tongue.Transparency = Shown

    if self.Beak then
        self.Beak.CFrame = Head
            * CFrame.new(Face.Mouth)
            * CFrame.new(0, -0.03 - Height * 0.8, 0.16)
            * CFrame.Angles(-Amount * 0.3, 0, 0)
        self.Beak.Transparency = Shown
    end
end

return Puppet