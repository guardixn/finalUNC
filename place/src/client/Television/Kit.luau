local RoundFlake: number = 60

local Kit = {}

Kit.Width = 1440
Kit.Height = 800
Kit.Rows = 536

Kit.Fonts = {
    Heavy = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy),
    Narrow = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold),
    Body = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.SemiBold)
}

Kit.Colors = {
    Night = Color3.fromRGB(9, 18, 40),
    Navy = Color3.fromRGB(16, 38, 82),
    Blue = Color3.fromRGB(36, 84, 156),
    Ice = Color3.fromRGB(176, 220, 255),
    Red = Color3.fromRGB(204, 36, 46),
    Amber = Color3.fromRGB(255, 186, 88),
    White = Color3.fromRGB(255, 255, 255)
}

function Kit.Make(ClassName: string, Parent: Instance?, Properties: {[string]: any}): any
    local Object: any = Instance.new(ClassName)
    if Object:IsA("GuiObject") then
        Object.BorderSizePixel = 0
    end

    for Name: string, Value: any in Properties do
        Object[Name] = Value
    end

    Object.Parent = Parent

    return Object
end

function Kit.Frame(
    Parent: Instance,
    X: number,
    Y: number,
    Width: number,
    Height: number,
    Color: Color3?,
    Layer: number?
): Frame
    return Kit.Make("Frame", Parent, {
        Position = UDim2.fromOffset(X, Y),
        Size = UDim2.fromOffset(Width, Height),
        BackgroundColor3 = Color or Kit.Colors.White,
        BackgroundTransparency = Color and 0 or 1,
        ZIndex = Layer or 1
    })
end

function Kit.Text(
    Parent: Instance,
    X: number,
    Y: number,
    Width: number,
    Height: number,
    Size: number,
    FontFace: Font,
    Color: Color3,
    Layer: number?
): TextLabel
    return Kit.Make("TextLabel", Parent, {
        Position = UDim2.fromOffset(X, Y),
        Size = UDim2.fromOffset(Width, Height),
        BackgroundTransparency = 1,
        FontFace = FontFace,
        TextSize = Size,
        TextColor3 = Color,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = "",
        ZIndex = Layer or 1
    })
end

function Kit.Round(Parent: Instance, Radius: number): ()
    Kit.Make("UICorner", Parent, {CornerRadius = UDim.new(0, Radius)})
end

function Kit.Shade(Parent: Instance, From: Color3, To: Color3, Rotation: number): UIGradient
    return Kit.Make("UIGradient", Parent, {
        Color = ColorSequence.new(From, To),
        Rotation = Rotation
    })
end

function Kit.Fade(Parent: Instance, From: number, To: number, Rotation: number): UIGradient
    return Kit.Make("UIGradient", Parent, {
        Transparency = NumberSequence.new(From, To),
        Rotation = Rotation
    })
end

function Kit.Disc(Parent: Instance, Width: number, Color: Color3, Transparency: number, Layer: number?): ImageLabel
    return Kit.Make("ImageLabel", Parent, {
        Size = UDim2.fromOffset(Width, Width),
        BackgroundTransparency = 1,
        Image = "rbxasset://textures/whiteCircle.png",
        ImageColor3 = Color,
        ImageTransparency = Transparency,
        ZIndex = Layer or 1
    })
end

function Kit.Glow(
    Parent: Instance,
    X: number,
    Y: number,
    Radius: number,
    Color: Color3,
    Strength: number,
    Layer: number?
): Frame
    local Glow: Frame = Kit.Frame(Parent, X, Y, 0, 0, nil, Layer)
    for Index = 1, 16 do
        local Ring: ImageLabel = Kit.Disc(Glow, Radius * 2 * (Index / 16) ^ 1.3, Color, 1 - Strength / 16)
        Ring.AnchorPoint = Vector2.new(0.5, 0.5)
    end

    return Glow
end

function Kit.Flake(Parent: Instance, X: number, Y: number, Size: number, Color: Color3, Layer: number?): Frame
    local Flake: Frame = Kit.Make("Frame", Parent, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(X, Y),
        Size = UDim2.fromOffset(Size, Size),
        BackgroundTransparency = 1,
        ZIndex = Layer or 1
    })
    local Thick: number = Size * 0.085

    local function Round(Bar: Frame): ()
        if Size >= RoundFlake then
            Kit.Make("UICorner", Bar, {CornerRadius = UDim.new(0.5, 0)})
        end
    end

    local function Bar(Angle: number, Reach: number, Length: number, Turn: number): ()
        local Radians: number = math.rad(Angle)
        Round(Kit.Make("Frame", Flake, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, math.sin(Radians) * Reach, 0.5, -math.cos(Radians) * Reach),
            Size = UDim2.fromOffset(Thick, Length),
            Rotation = Angle + Turn,
            BackgroundColor3 = Color
        }))
    end

    for Angle = 0, 120, 60 do
        Bar(Angle, 0, Size, 0)
    end

    for Angle = 0, 300, 60 do
        local Side: number = math.rad(Angle)
        local Reach: number = Size * 0.36
        for _, Turn: number in {-45, 45} do
            local Shift: number = math.rad(Angle + Turn)
            local X2: number = math.sin(Side) * Reach + math.sin(Shift) * Size * 0.075
            local Y2: number = -math.cos(Side) * Reach - math.cos(Shift) * Size * 0.075
            Round(Kit.Make("Frame", Flake, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, X2, 0.5, Y2),
                Size = UDim2.fromOffset(Thick * 0.85, Size * 0.19),
                Rotation = Angle + Turn,
                BackgroundColor3 = Color
            }))
        end
    end

    return Flake
end

function Kit.Snowfall(
    Parent: Instance,
    Width: number,
    Height: number,
    Count: number,
    Biggest: number,
    Layer: number?
): (Time: number) -> ()
    local Random: Random = Random.new(Count * 7 + Width)
    local Flakes: {{Object: ImageLabel, X: number, Phase: number, Speed: number, Sway: number}} = {}
    for _ = 1, Count do
        local Depth: number = Random:NextNumber(0.35, 1)
        table.insert(Flakes, {
            Object = Kit.Disc(Parent, Biggest * Depth, Kit.Colors.White, 0.75 - Depth * 0.6, Layer),
            X = Random:NextNumber(0, Width),
            Phase = Random:NextNumber(),
            Speed = Depth * 0.11,
            Sway = Random:NextNumber(8, 34)
        })
    end

    return function(Time: number)
        for _, v: {Object: ImageLabel, X: number, Phase: number, Speed: number, Sway: number} in Flakes do
            local Fall: number = (v.Phase + Time * v.Speed) % 1
            v.Object.Position =
                UDim2.fromOffset(v.X + math.sin(Time * 0.7 + v.Phase * 40) * v.Sway, Fall * (Height + 40) - 20)
        end
    end
end

function Kit.Ease(Value: number): number
    local Alpha: number = math.clamp(Value, 0, 1)

    return Alpha * Alpha * (3 - 2 * Alpha)
end

function Kit.Rise(Value: number): number
    return 1 - (1 - math.clamp(Value, 0, 1)) ^ 3
end

function Kit.Pop(Value: number): number
    local Alpha: number = math.clamp(Value, 0, 1) - 1

    return 1 + 2.7 * Alpha ^ 3 + 1.7 * Alpha ^ 2
end

return Kit