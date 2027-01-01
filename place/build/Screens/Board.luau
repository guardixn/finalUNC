local ReplicatedFirst: ReplicatedFirst = game:GetService("ReplicatedFirst")

local Mark = require(ReplicatedFirst.Loading.Mark)

local Frame: CFrame = CFrame.new(23.35, 12.7, -20.4) * CFrame.Angles(0, math.pi / 2, 0)
local Panel: Color3, Bright: Color3 = Color3.fromRGB(23, 24, 26), Color3.fromRGB(242, 242, 243)

local function AddBanner(Parent: BasePart, Face: Enum.NormalId): ()
    local Gui: SurfaceGui = Instance.new("SurfaceGui")
    Gui.Face = Face
    Gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    Gui.PixelsPerStud = 100
    Gui.LightInfluence = 0.35
    Gui.MaxDistance = 90

    local Logo: Frame = Mark.New(Gui, 8.4, Bright, Mark.Amber)
    Logo.AnchorPoint = Vector2.new(0, 0.5)
    Logo.Position = UDim2.new(0, 62, 0.5, 0)

    local Label: TextLabel = Instance.new("TextLabel")
    Label.AnchorPoint = Vector2.new(0, 0.5)
    Label.Position = UDim2.new(0, 356, 0.5, 0)
    Label.Size = UDim2.fromOffset(420, 150)
    Label.BackgroundTransparency = 1
    Label.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
    Label.TextSize = 100
    Label.TextColor3 = Bright
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.Text = "finalUNC"
    Label.Parent = Gui
    Gui.Parent = Parent
end

return function(Screens: any): ()
    local Board: Model = Instance.new("Model")
    Board.Name = "StatusBoard"

    local Sheet: Part = Screens.Block(Board, "Banner", "Paper", Vector3.new(8.1, 2.9, 0.16), Frame)
    Sheet.Color = Panel
    for _, Side: number in {-1, 1} do
        Screens.Block(Board, "Rail", "Walnut", Vector3.new(8.6, 0.26, 0.34), Frame * CFrame.new(0, Side * 1.5, 0))
        Screens.Block(Board, "Rail", "Walnut", Vector3.new(0.26, 2.9, 0.34), Frame * CFrame.new(Side * 4.17, 0, 0))
        Screens.Block(Board, "Strap", "Iron", Vector3.new(0.24, 1.3, 0.12), Frame * CFrame.new(Side * 3, 1.9, 0.2))
    end

    AddBanner(Sheet, Enum.NormalId.Front)
    AddBanner(Sheet, Enum.NormalId.Back)
    Board.Parent = Screens.Reset("StatusBoard")
end
