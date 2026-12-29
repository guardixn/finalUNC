local ReplicatedFirst: ReplicatedFirst = game:GetService("ReplicatedFirst")

local Mark = require(ReplicatedFirst.Loading.Mark)

local Frame: CFrame = CFrame.new(23.35, 12.7, -20.4) * CFrame.Angles(0, math.pi / 2, 0)
local Notes: {{Name: string, Meaning: string, Ink: Color3, Paper: Color3, Lean: number}} = {
    {
        Name = "finalUNC",
        Meaning = "What the words in your result mean",
        Ink = Color3.fromRGB(66, 40, 26),
        Paper = Color3.fromRGB(244, 236, 214),
        Lean = 0
    },
    {
        Name = "Working",
        Meaning = "Every check passed. Well done.",
        Ink = Color3.fromRGB(38, 116, 66),
        Paper = Color3.fromRGB(214, 234, 206),
        Lean = 2
    },
    {
        Name = "Partial",
        Meaning = "It works, but an edge case failed.",
        Ink = Color3.fromRGB(164, 98, 12),
        Paper = Color3.fromRGB(250, 226, 160),
        Lean = -2.5
    },
    {
        Name = "Broken",
        Meaning = "A core check failed. Do not rely on it.",
        Ink = Color3.fromRGB(172, 40, 40),
        Paper = Color3.fromRGB(248, 208, 196),
        Lean = 1.5
    },
    {
        Name = "Missing",
        Meaning = "This executor does not have it.",
        Ink = Color3.fromRGB(104, 66, 152),
        Paper = Color3.fromRGB(226, 214, 240),
        Lean = -1.5
    },
    {
        Name = "Skipped",
        Meaning = "Cannot run here, so it does not count.",
        Ink = Color3.fromRGB(72, 86, 108),
        Paper = Color3.fromRGB(216, 224, 234),
        Lean = 2.5
    }
}

local function AddText(
    Parent: Instance,
    Y: number,
    Height: number,
    Size: number,
    Weight: Enum.FontWeight,
    Ink: Color3,
    Text: string
): ()
    local Label: TextLabel = Instance.new("TextLabel")
    Label.Position = UDim2.fromOffset(14, Y)
    Label.Size = UDim2.new(1, -28, 0, Height)
    Label.BackgroundTransparency = 1
    Label.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Weight)
    Label.TextSize = Size
    Label.TextColor3 = Ink
    Label.TextWrapped = true
    Label.Text = Text
    Label.Parent = Parent
end

local function AddTag(Screens: any, Board: Model): ()
    local Place: CFrame = Frame * CFrame.new(0, -2.26, -0.02)
    local Tag: Part = Screens.Block(Board, "Tag", "Walnut", Vector3.new(1.7, 1.06, 0.14), Place)
    for _, Side: number in {-1, 1} do
        Screens.Block(Board, "Strap", "Iron", Vector3.new(0.05, 0.24, 0.05), Place * CFrame.new(Side * 0.6, 0.62, 0))
    end

    local Gui: SurfaceGui = Instance.new("SurfaceGui")
    Gui.Face = Enum.NormalId.Front
    Gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    Gui.PixelsPerStud = 100
    Gui.LightInfluence = 0.8
    Gui.MaxDistance = 38
    local Logo: Frame = Mark.New(Gui, 3.6, Color3.fromRGB(240, 222, 190), Mark.Amber)
    Logo.AnchorPoint = Vector2.new(0.5, 0.5)
    Logo.Position = UDim2.fromScale(0.5, 0.5)
    Gui.Parent = Tag
end

return function(Screens: any): ()
    local Board: Model = Instance.new("Model")
    Board.Name = "StatusBoard"

    Screens.Block(Board, "Cork", "Cork", Vector3.new(8.1, 2.9, 0.16), Frame)
    for _, Side: number in {-1, 1} do
        Screens.Block(Board, "Rail", "Walnut", Vector3.new(8.6, 0.26, 0.34), Frame * CFrame.new(0, Side * 1.5, 0))
        Screens.Block(Board, "Rail", "Walnut", Vector3.new(0.26, 2.9, 0.34), Frame * CFrame.new(Side * 4.17, 0, 0))
        Screens.Block(Board, "Strap", "Iron", Vector3.new(0.24, 1.3, 0.12), Frame * CFrame.new(Side * 3, 1.9, 0.2))
    end

    local Joke: SurfaceGui = Instance.new("SurfaceGui")
    Joke.Face = Enum.NormalId.Back
    Joke.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    Joke.PixelsPerStud = 100
    Joke.LightInfluence = 0.4
    Joke.MaxDistance = 24
    local Ink: Color3 = Color3.fromRGB(74, 44, 28)
    AddText(Joke, 74, 80, 78, Enum.FontWeight.ExtraBold, Ink, "Nothing to test here")
    AddText(
        Joke,
        160,
        50,
        38,
        Enum.FontWeight.SemiBold,
        Ink,
        "This is the back of the board. The view is to your right."
    )
    Joke.Parent = Board:FindFirstChild("Cork")

    for Index: number, v in Notes do
        local Column: number, Row: number = (Index - 1) % 3, (Index - 1) // 3
        local Center: CFrame = Frame
            * CFrame.new(2.68 - Column * 2.68, 0.72 - Row * 1.44, -0.1)
            * CFrame.Angles(0, 0, math.rad(v.Lean))
        local Note: Part = Screens.Block(Board, v.Name, "Paper", Vector3.new(2.5, 1.3, 0.03), Center)
        Note.Color = v.Paper

        local Gui: SurfaceGui = Instance.new("SurfaceGui")
        Gui.Face = Enum.NormalId.Front
        Gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        Gui.PixelsPerStud = 100
        Gui.LightInfluence = 0.55
        Gui.MaxDistance = 38
        AddText(Gui, 12, 52, 54, Enum.FontWeight.ExtraBold, v.Ink, v.Name)
        AddText(Gui, 64, 60, 27, Enum.FontWeight.SemiBold, Color3.fromRGB(52, 44, 40), v.Meaning)
        Gui.Parent = Note

        local Pin: Part =
            Screens.Block(Board, "Pin", "Pin", Vector3.new(0.14, 0.14, 0.14), Center * CFrame.new(0, 0.58, -0.07))
        Pin.Shape = Enum.PartType.Ball
    end

    AddTag(Screens, Board)
    Board.Parent = Screens.Reset("StatusBoard")
end