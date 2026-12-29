local ReplicatedFirst: ReplicatedFirst = game:GetService("ReplicatedFirst")

local Mark = require(ReplicatedFirst.Loading.Mark)

local LogoPlace: CFrame = CFrame.new(-34.6, 12.4, -25.42)

local function AddLogo(Cabin: any, Folder: Folder): ()
    local Low: Vector3, High: Vector3 =
        LogoPlace.Position - Vector3.new(2.3, 0, 0), LogoPlace.Position + Vector3.new(2.3, 0, 0)
    Cabin.Timber(Folder, "Pine", Low, High, 0.2, 2.9).Name = "Logo"
    for _, X: number in {-1.7, 1.7} do
        local Foot: Vector3 = LogoPlace.Position + Vector3.new(X, 1.4, 0.02)
        Cabin.Rod(Folder, "Iron", Foot, LogoPlace.Position + Vector3.new(0, 2.7, -0.1), 0.05)
    end

    local Face: BasePart = Cabin.Part(
        Folder,
        "Hidden",
        Vector3.new(4.4, 2.8, 0.02),
        LogoPlace * CFrame.new(0, 0, 0.13) * CFrame.Angles(0, math.pi, 0)
    )
    Face.Name = "LogoFace"

    local Gui: SurfaceGui = Instance.new("SurfaceGui")
    Gui.Face = Enum.NormalId.Front
    Gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    Gui.PixelsPerStud = 80
    Gui.LightInfluence = 1
    Gui.MaxDistance = 60
    local Logo: Frame = Mark.New(Gui, 7.6, Color3.fromRGB(58, 34, 20), Color3.fromRGB(196, 116, 20))
    Logo.AnchorPoint = Vector2.new(0.5, 0.5)
    Logo.Position = UDim2.fromScale(0.5, 0.5)
    Gui.Parent = Face
end

return function(Cabin: any): string
    local Folder: Folder = Cabin.Start("Door")
    local Rng: Random = Cabin.Random

    for _, X: number in {-30.45, -21.55} do
        Cabin.Timber(Folder, "Trim", Vector3.new(X, 4, -27), Vector3.new(X, 16.4, -27), 0.9, 2.3, Vector3.zAxis)
    end

    Cabin.Timber(Folder, "Trim", Vector3.new(-31.2, 16.35, -27), Vector3.new(-20.8, 16.35, -27), 2.5, 0.9)
    Cabin.Timber(Folder, "Trim", Vector3.new(-30, 13.4, -27), Vector3.new(-22, 13.4, -27), 1.9, 0.8)
    Cabin.Box(Folder, "Slab", Vector3.new(-30, 3.9, -28.2), Vector3.new(-22, 4.12, -25.9))
    Cabin.Box(Folder, "Glass", Vector3.new(-30, 13.8, -27.04), Vector3.new(-22, 15.9, -26.96))

    for X: number = -28, -24, 2 do
        Cabin.Timber(Folder, "Trim", Vector3.new(X, 13.8, -27), Vector3.new(X, 15.9, -27), 0.24, 0.6, Vector3.zAxis)
    end

    local Strap: BasePart = Cabin.Shape("Strap", function(Parent: Folder)
        local Parts: {BasePart} = {
            Cabin.Box(Parent, "Iron", Vector3.new(0, -0.2, -0.05), Vector3.new(2.9, 0.2, 0.05)),
            Cabin.Part(
                Parent,
                "Iron",
                Vector3.new(0.42, 0.42, 0.1),
                CFrame.new(3.02, 0, 0) * CFrame.Angles(0, 0, math.pi / 4)
            ),
            Cabin.Rod(Parent, "Iron", Vector3.new(2.62, 0.24, -0.05), Vector3.new(2.62, 0.24, 0.05), 0.36),
            Cabin.Rod(Parent, "Iron", Vector3.new(2.62, -0.24, -0.05), Vector3.new(2.62, -0.24, 0.05), 0.36),
            Cabin.Rod(Parent, "Iron", Vector3.new(-0.12, -0.5, 0.02), Vector3.new(-0.12, 0.5, 0.02), 0.32)
        }

        for Index: number = 0, 4 do
            table.insert(
                Parts,
                Cabin.Rod(
                    Parent,
                    "Iron",
                    Vector3.new(0.3 + Index * 0.52, 0, 0),
                    Vector3.new(0.3 + Index * 0.52, 0, 0.13),
                    0.18
                )
            )
        end

        return Cabin.Join(Parts)
    end)

    Cabin.Solid(Cabin.Box(Folder, "Gap", Vector3.new(-30, 4, -27.1), Vector3.new(-22, 13, -26.95)))

    for _, Side: number in {-1, 1} do
        local Hinge: number = -26 + Side * 4
        local Lean: number = -Side

        for Index: number = 0, 4 do
            local X: number = -26 + Side * (0.42 + Index * 0.79)
            local Deep: number = Rng:NextNumber(0.3, 0.36)
            Cabin.Timber(
                Folder,
                "Board",
                Vector3.new(X, 4.16, -26.98 + Deep / 2),
                Vector3.new(X, 13, -26.98 + Deep / 2),
                0.76,
                Deep,
                Vector3.zAxis
            )
            Cabin.Box(Folder, "Board", Vector3.new(X - 0.38, 4.16, -27.35), Vector3.new(X + 0.38, 13, -27.1))
        end

        for _, Y: number in {5.4, 8.7, 12} do
            Cabin.Timber(
                Folder,
                "Timber",
                Vector3.new(Hinge + Lean * 0.05, Y, -26.52),
                Vector3.new(Hinge + Lean * 3.9, Y, -26.52),
                0.26,
                0.8
            )
            Cabin.Stamp(
                Folder,
                "Iron",
                Strap,
                CFrame.new(Hinge, Y, -26.33) * CFrame.Angles(0, 0, Side == 1 and math.pi or 0)
            )
        end

        for _, Y: number in {5.8, 9.1} do
            Cabin.Timber(
                Folder,
                "Timber",
                Vector3.new(Hinge + Lean * 0.4, Y, -26.55),
                Vector3.new(Hinge + Lean * 3.5, Y + 2.5, -26.55),
                0.22,
                0.55
            )
        end

        Cabin.Mesh(
            Folder,
            "Iron",
            "Ring",
            Vector3.new(0.86, 1.04, 0.4),
            CFrame.new(-26 + Side * 0.52, 8.55, -26.16) * CFrame.Angles(0, math.pi, 0)
        )

        for _, X: number in {0.95, 3.2} do
            local Center: number = -26 + Side * X
            Cabin.Box(Folder, "Iron", Vector3.new(Center - 0.16, 7.1, -26.45), Vector3.new(Center + 0.16, 8.05, -26.3))
            Cabin.Box(Folder, "Iron", Vector3.new(Center - 0.16, 7, -26.45), Vector3.new(Center + 0.16, 7.15, -25.7))
            Cabin.Box(Folder, "Iron", Vector3.new(Center - 0.16, 7, -25.82), Vector3.new(Center + 0.16, 7.9, -25.7))
        end
    end

    Cabin.Timber(Folder, "Log", Vector3.new(-29.7, 7.46, -26.07), Vector3.new(-22.3, 7.46, -26.07), 0.42, 0.62)

    local Board: BasePart =
        Cabin.Timber(Folder, "Pine", Vector3.new(-27.7, 5.75, -25.72), Vector3.new(-24.3, 5.75, -25.72), 0.16, 1.3)
    Board.Name = "Sign"

    for _, X: number in {-27.3, -24.7} do
        Cabin.Rod(Folder, "Iron", Vector3.new(X, 6.35, -25.74), Vector3.new(X, 7.2, -25.8), 0.05)
    end

    local Face: SurfaceGui = Instance.new("SurfaceGui")
    Face.Name = "Text"
    Face.Face = Enum.NormalId.Front
    Face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    Face.PixelsPerStud = 80
    Face.LightInfluence = 1
    Face.MaxDistance = 60

    local Plaque: BasePart = Cabin.Part(
        Folder,
        "Hidden",
        Vector3.new(3.2, 1.2, 0.02),
        CFrame.new(-26, 5.75, -25.62) * CFrame.Angles(0, math.pi, 0)
    )
    Plaque.Name = "SignText"
    Face.Parent = Plaque

    local Text: TextLabel = Instance.new("TextLabel")
    Text.BackgroundTransparency = 1
    Text.Size = UDim2.fromScale(1, 1)
    Text.Font = Enum.Font.Antique
    Text.Text = "SNOWED IN\nplease stay for cocoa"
    Text.TextColor3 = Color3.fromRGB(46, 28, 16)
    Text.TextScaled = true
    Text.Parent = Face
    AddLogo(Cabin, Folder)

    return Cabin.Finish(Folder)
end