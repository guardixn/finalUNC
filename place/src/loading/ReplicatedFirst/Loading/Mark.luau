--!strict
type Piece = {
    Corner: Vector2,
    Size: Vector2,
    LoopCorner: Vector2,
    LoopSize: Vector2
}

local Size: Vector2 = Vector2.new(31, 19)
local DotCorner: Vector2, DotSize: number = Vector2.new(27, 15), 4
local LineWidth: number, LoopRadius: number = 3, 2
local Tall: Vector2, Wide: Vector2 = Vector2.new(4, 26), Vector2.new(20, 13)
local Pieces: {Piece} = {
    {Corner = Vector2.new(0, 0), Size = Vector2.new(5, 19), LoopCorner = Vector2.new(3, -10), LoopSize = Tall},
    {Corner = Vector2.new(5, 5), Size = Vector2.new(5, 14), LoopCorner = Vector2.new(-2, -15), LoopSize = Tall},
    {Corner = Vector2.new(7, 0), Size = Vector2.new(5, 14), LoopCorner = Vector2.new(3, 3), LoopSize = Tall},
    {Corner = Vector2.new(12, 0), Size = Vector2.new(5, 19), LoopCorner = Vector2.new(-2, 3), LoopSize = Tall},
    {Corner = Vector2.new(19, 0), Size = Vector2.new(12, 10), LoopCorner = Vector2.new(3, 3), LoopSize = Wide},
    {Corner = Vector2.new(19, 10), Size = Vector2.new(6, 9), LoopCorner = Vector2.new(3, -7), LoopSize = Wide}
}

local Mark = {Size = Size, Amber = Color3.fromRGB(255, 178, 36)}

local function Box(Parent: Instance?, Corner: Vector2, Area: Vector2, Scale: number): Frame
    local Object: Frame = Instance.new("Frame")
    Object.BackgroundTransparency = 1
    Object.BorderSizePixel = 0
    Object.Position = UDim2.fromOffset(Corner.X * Scale, Corner.Y * Scale)
    Object.Size = UDim2.fromOffset(Area.X * Scale, Area.Y * Scale)
    Object.Parent = Parent

    return Object
end

local function Round(Object: Frame, Radius: number): ()
    local Corner: UICorner = Instance.new("UICorner")
    Corner.CornerRadius = UDim.new(0, Radius)
    Corner.Parent = Object
end

function Mark.New(Parent: Instance?, Scale: number, Ink: Color3, Stop: Color3): Frame
    local Object: Frame = Box(nil, Vector2.zero, Size, Scale)
    Object.Name = "Mark"

    for _, v: Piece in Pieces do
        local Part: Frame = Box(Object, v.Corner, v.Size, Scale)
        Part.ClipsDescendants = true
        local Loop: Frame = Box(Part, v.LoopCorner, v.LoopSize, Scale)
        Round(Loop, LoopRadius * Scale)

        local Line: UIStroke = Instance.new("UIStroke")
        Line.Color = Ink
        Line.Thickness = LineWidth * Scale
        Line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        Line.Parent = Loop
    end

    local Dot: Frame = Box(Object, DotCorner, Vector2.one * DotSize, Scale)
    Dot.BackgroundTransparency = 0
    Dot.BackgroundColor3 = Stop
    Round(Dot, DotSize * Scale / 2)
    Object.Parent = Parent

    return Object
end

return Mark