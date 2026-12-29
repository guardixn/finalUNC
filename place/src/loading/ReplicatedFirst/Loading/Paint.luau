--!strict
local Paint = {}

function Paint.Box(Parent: Instance, X: number, Y: number, Width: number, Height: number, Color: Color3, Layer: number): Frame
    local Box: Frame = Instance.new("Frame")
    Box.AnchorPoint = Vector2.new(0.5, 0.5)
    Box.Position = UDim2.fromScale(X, Y)
    Box.Size = UDim2.fromScale(Width, Height)
    Box.BackgroundColor3 = Color
    Box.BorderSizePixel = 0
    Box.ZIndex = Layer
    Box.Parent = Parent

    return Box
end

function Paint.Round(Parent: Instance, Radius: number): ()
    local Corner: UICorner = Instance.new("UICorner")
    Corner.CornerRadius = UDim.new(Radius, 0)
    Corner.Parent = Parent
end

function Paint.Dot(Parent: Instance, X: number, Y: number, Size: number, Color: Color3, Layer: number): Frame
    local Dot: Frame = Paint.Box(Parent, X, Y, Size, Size, Color, Layer)
    Dot.SizeConstraint = Enum.SizeConstraint.RelativeYY
    Paint.Round(Dot, 0.5)

    return Dot
end

function Paint.Shade(Parent: Instance, Colors: ColorSequence): ()
    local Shade: UIGradient = Instance.new("UIGradient")
    Shade.Color = Colors
    Shade.Rotation = 90
    Shade.Parent = Parent
end

function Paint.Text(Parent: Instance, Y: number, Height: number, Color: Color3, Letters: Font, Text: string): TextLabel
    local Label: TextLabel = Instance.new("TextLabel")
    Label.AnchorPoint = Vector2.new(0.5, 0.5)
    Label.Position = UDim2.fromScale(0.5, Y)
    Label.Size = UDim2.fromScale(1, Height)
    Label.BackgroundTransparency = 1
    Label.FontFace = Letters
    Label.TextColor3 = Color
    Label.TextScaled = true
    Label.Text = Text
    Label.ZIndex = 5
    Label.Parent = Parent

    return Label
end

return Paint