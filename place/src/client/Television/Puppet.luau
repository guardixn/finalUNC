--!strict
local Faces = require(script.Parent.Faces)
local Kit = require(script.Parent.Kit)
local Mouth = require(script.Parent.Mouth)
local Rig = require(script.Parent.Rig)

type Piece = {
    Object: BasePart,
    Offset: CFrame,
    Group: string
}
export type Puppet = {
    Face: Faces.Face,
    Model: Model,
    Pieces: {Piece},
    Lids: {Piece},
    Mouth: Mouth.Mouth,
    Groups: {[string]: CFrame},
    Seed: number,
    Blinks: boolean,
    Open: number,
    Round: number,
    Look: number,
    Point: number
}

local LashColor: Color3 = Color3.fromRGB(38, 28, 30)
local LeftWing: CFrame = CFrame.new(-1.02, -0.8, 0)
local RightWing: CFrame = CFrame.new(1.02, -0.8, 0)

local Puppet = {}

local function AddLids(Model: Model, Face: Faces.Face): {Piece}
    local Lids: {Piece} = {}
    local Size: Vector3 = Face.EyeSize
    for _, v: Vector3 in Face.Eyes do
        table.insert(Lids, {
            Object = Mouth.Ellipsoid(Model, Size, Face.Skin),
            Offset = CFrame.new(v),
            Group = "Head"
        })
        table.insert(Lids, {
            Object = Mouth.Ellipsoid(Model, Vector3.new(Size.X * 0.8, Size.Y * 0.13, Size.Z * 1.3), LashColor),
            Offset = CFrame.new(v - Vector3.new(0, Size.Y * 0.12, 0)),
            Group = "Head"
        })
    end

    return Lids
end

function Puppet.New(Name: string, Store: Instance, Parent: Instance): Puppet
    local Face: Faces.Face = Faces[Name]
    local Model: Model = (Store:FindFirstChild(Face.Model) :: Model):Clone()
    local Pieces: {Piece} = {}
    for _, v: Instance in Model:GetChildren() do
        if v:IsA("BasePart") then
            table.insert(Pieces, {Object = v, Offset = v.CFrame, Group = v.Name})
        end
    end

    local Result: Puppet = {
        Face = Face,
        Model = Model,
        Pieces = Pieces,
        Lids = AddLids(Model, Face),
        Mouth = Mouth.New(Model, Face),
        Groups = {},
        Seed = #Name * 13.7,
        Blinks = false,
        Open = 0,
        Round = 0,
        Look = 0,
        Point = 0
    }

    Rig.Add(Model)
    Model.Parent = Parent

    return Result
end

local function IsBlinking(Seed: number, Time: number): boolean
    local Beat: number = (Time + Seed) / 3.1
    local Cycle: number = math.floor(Beat)
    local Start: number = math.noise(Cycle * 0.77, Seed) * 0.4 + 0.5
    local Moment: number = (Beat - Cycle - Start) * 3.1

    return Moment > 0 and Moment < 0.13 or Cycle % 4 == 0 and Moment > 0.26 and Moment < 0.37
end

local function Blink(Self: Puppet, Head: CFrame, Time: number): ()
    local Blinks: boolean = IsBlinking(Self.Seed, Time)
    if not Blinks and not Self.Blinks then
        return
    end

    Self.Blinks = Blinks
    for _, v: Piece in Self.Lids do
        v.Object.CFrame = Blinks and Head * v.Offset or Rig.Away
    end
end

function Puppet.Hide(Self: Puppet): ()
    Self.Blinks, Self.Open = false, 0
    Mouth.Pose(Self.Mouth, Rig.Away, 0, 0)
    for _, v: Piece in Self.Pieces do
        v.Object.CFrame = Rig.Away
    end

    for _, v: Piece in Self.Lids do
        v.Object.CFrame = Rig.Away
    end
end

local function MoveWings(Self: Puppet, Head: CFrame, Time: number, Busy: number): ()
    local Flap: number = math.abs(math.noise(Time * 1.6, Self.Seed + 3) * 0.7 * Busy)
    local Raise: CFrame = CFrame.Angles(0, 0, -0.15 - Flap - Self.Point * 1.5)

    Self.Groups.Body = Head
    Self.Groups.LeftWing = Head * LeftWing * Raise * LeftWing:Inverse()
    Self.Groups.RightWing = Head * RightWing * CFrame.Angles(0, 0, 0.15 + Flap) * RightWing:Inverse()
end

function Puppet.Pose(
    Self: Puppet,
    Root: CFrame,
    Time: number,
    DeltaTime: number,
    Speech: Kit.Speech?,
    Look: number,
    Point: number
): ()
    local Open: number, Round: number = 0, 0
    if Speech then
        Open, Round = Mouth.Listen(Speech.Text, Speech.Progress)
    end

    local Fast: number, Slow: number = 1 - math.exp(-DeltaTime * 26), 1 - math.exp(-DeltaTime * 4)
    Self.Open += (Open - Self.Open) * Fast
    Self.Round += (Round - Self.Round) * Fast
    Self.Look += (Look - Self.Look) * Slow
    Self.Point += (Point - Self.Point) * Slow

    local Seed: number, Busy: number = Self.Seed, Open > 0 and 1 or 0.35
    local Yaw: number = math.noise(Time * 0.42, Seed) * 0.34 * Busy + Self.Look
    local Pitch: number = math.noise(Time * 0.9, Seed + 9) * 0.2 * Busy - Self.Open * 0.05
    local Roll: number = math.noise(Time * 0.36, Seed + 21) * 0.24 * Busy
    local Breath: number = math.sin(Time * 1.9 + Seed) * 0.018
    local Hop: number = math.abs(math.noise(Time * 1.4, Seed + 40)) * 0.12 * Busy
    local Neck: Vector3 = Self.Face.Neck
    local Body: CFrame = Root * CFrame.new(0, Breath + Hop * 0.4, 0) * CFrame.Angles(0, Yaw * 0.25, Roll * 0.25)
    local Head: CFrame = Body * CFrame.new(Neck) * CFrame.Angles(Pitch, Yaw, Roll) * CFrame.new(-Neck)

    Self.Groups.Body, Self.Groups.Head = Body, Head
    if Self.Mouth.Beak then
        MoveWings(Self, Head, Time, Busy)
    end

    for _, v: Piece in Self.Pieces do
        v.Object.CFrame = Self.Groups[v.Group] * v.Offset
    end

    Blink(Self, Head, Time)
    Mouth.Pose(Self.Mouth, Head, Self.Open, Self.Round)
end

return Puppet