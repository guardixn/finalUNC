return function(Cabin: any): string
    local Folder: Folder = Cabin.Start("Windows")

    local function AddFrost(Center: Vector3, Wide: number, High: number, Clear: number): ()
        local Sheet: Part = Cabin.Part(Folder, "Hidden", Vector3.new(Wide, High, 0.02), CFrame.new(Center))
        Sheet.Name = "Frost"

        for Index: number, Tile: number in {8, 3.4} do
            local Image: Texture = Instance.new("Texture")
            Image.Face = Center.Z < 0 and Enum.NormalId.Back or Enum.NormalId.Front
            Image.Texture = "rbxasset://textures/particles/smoke_main.dds"
            Image.Color3 = Color3.fromRGB(236, 246, 255)
            Image.Transparency = Clear
            Image.StudsPerTileU = Tile
            Image.StudsPerTileV = High
            Image.OffsetStudsU = Index == 1 and Tile / 2 or 0
            Image.Parent = Sheet
        end
    end

    local function AddWindow(MinX: number, MaxX: number, MinY: number, MaxY: number, Side: number): ()
        local Room: number = Side * 25.95
        local Far: number = Side * 28.05
        local Middle: number = Side * 27

        for _, X: number in {MinX - 0.35, MaxX + 0.35} do
            Cabin.Timber(
                Folder,
                "Trim",
                Vector3.new(X, MinY - 0.3, Middle),
                Vector3.new(X, MaxY + 0.3, Middle),
                0.75,
                2.2,
                Vector3.zAxis
            )
        end

        Cabin.Timber(
            Folder,
            "Trim",
            Vector3.new(MinX - 0.9, MaxY + 0.5, Middle),
            Vector3.new(MaxX + 0.9, MaxY + 0.5, Middle),
            2.3,
            1.05
        )
        Cabin.Timber(
            Folder,
            "Trim",
            Vector3.new(MinX - 0.9, MinY - 0.2, Side * 26.5),
            Vector3.new(MaxX + 0.9, MinY - 0.2, Side * 26.5),
            2.2,
            0.42
        )
        Cabin.Box(
            Folder,
            "Trim",
            Vector3.new(MinX - 0.7, MinY - 0.75, math.min(Room, Room + Side * 0.4)),
            Vector3.new(MaxX + 0.7, MinY - 0.4, math.max(Room, Room + Side * 0.4))
        )
        Cabin.Box(
            Folder,
            "Snow",
            Vector3.new(MinX, MinY - 0.1, math.min(Middle + Side * 0.12, Far)),
            Vector3.new(MaxX, MinY + 0.22, math.max(Middle + Side * 0.12, Far))
        )
        Cabin.Rod(
            Folder,
            "Snow",
            Vector3.new(MinX, MinY + 0.08, Side * 27.75),
            Vector3.new(MaxX, MinY + 0.08, Side * 27.75),
            0.72
        )
    end

    AddWindow(-14, 34, 6, 21, -1)
    Cabin.Box(Folder, "Glass", Vector3.new(-14, 6, -27.04), Vector3.new(34, 21, -26.96))
    AddFrost(Vector3.new(10, 6.1, -26.94), 48, 5.4, 0.55)
    AddFrost(Vector3.new(10, 16.6, -26.94), 48, 4.4, 0.65)

    for X: number = -14, 26, 8 do
        local Left: number = X == -14 and X or X + 0.28
        local Right: number = X == 26 and X + 8 or X + 7.72

        if X > -14 then
            Cabin.Timber(Folder, "Trim", Vector3.new(X, 6, -27), Vector3.new(X, 21, -27), 0.56, 1.3, Vector3.zAxis)
        end

        Cabin.Timber(Folder, "Trim", Vector3.new(Left, 16.6, -27), Vector3.new(Right, 16.6, -27), 0.9, 0.42)
        Cabin.Timber(Folder, "Trim", Vector3.new(Left, 6.12, -27), Vector3.new(Right, 6.12, -27), 0.6, 0.3)
        Cabin.Timber(Folder, "Trim", Vector3.new(Left, 20.88, -27), Vector3.new(Right, 20.88, -27), 0.6, 0.3)

        for _, Third: number in {8 / 3, 16 / 3} do
            Cabin.Box(
                Folder,
                "Trim",
                Vector3.new(X + Third - 0.09, 16.7, -27.2),
                Vector3.new(X + Third + 0.09, 21, -26.8)
            )
        end

        for _, Edge: number in {Left + 0.09, Right - 0.09} do
            Cabin.Box(Folder, "Trim", Vector3.new(Edge - 0.09, 6.2, -27.25), Vector3.new(Edge + 0.09, 20.9, -26.75))
        end
    end

    for _, X: number in {-30, 32} do
        AddWindow(X - 3, X + 3, 8, 14, 1)
        AddFrost(Vector3.new(X, 8.1, 26.94), 6, 4.6, 0.5)
        Cabin.Box(Folder, "Glass", Vector3.new(X - 3, 8, 26.96), Vector3.new(X + 3, 14, 27.04))

        Cabin.Timber(Folder, "Trim", Vector3.new(X, 8, 27), Vector3.new(X, 14, 27), 0.32, 0.7, Vector3.zAxis)
        Cabin.Timber(Folder, "Trim", Vector3.new(X - 3, 11.4, 27), Vector3.new(X + 3, 11.4, 27), 0.6, 0.3)
        Cabin.Timber(Folder, "Trim", Vector3.new(X - 3, 8.12, 27), Vector3.new(X + 3, 8.12, 27), 0.6, 0.3)
    end

    local function AddWedge(X: number, Near: number, Far: number, Side: number): ()
        local Top: number = 38 - Near * 20 / 28
        local Bottom: number = 38 - Far * 20 / 28
        local Glass: Part = Cabin.Part(
            Folder,
            "Glass",
            Vector3.new(0.08, Top - Bottom, Far - Near),
            CFrame.new(X, (Top + Bottom) / 2, Side * (Near + Far) / 2) * CFrame.Angles(0, Side == 1 and math.pi or 0, 0)
        )
        Glass.Shape = Enum.PartType.Wedge
    end

    for _, X: number in {-41, 41} do
        local Near: number = X < 0 and 6 or 0

        for _, Side: number in {-1, 1} do
            AddWedge(X, Near, 18.2, Side)

            local From: Vector3 = Vector3.new(X, 38 - Near * 20 / 28 + 0.1, Side * Near)
            local To: Vector3 = Vector3.new(X, 24.9, Side * 18.35)
            Cabin.Timber(Folder, "Trim", From, To, 1.9, 0.6)

            local Inner: Vector3 = Vector3.new(-math.sign(X) * 0.95, 0.42, 0)
            Cabin.Timber(Folder, "Timber", From + Inner, To + Inner + (To - From).Unit * 0.9, 0.34, 1.25)

            for _, Z: number in X < 0 and {6, 12} or {4.6, 9.2, 13.8} do
                Cabin.Timber(
                    Folder,
                    "Trim",
                    Vector3.new(X, 25, Side * Z),
                    Vector3.new(X, 38 - Z * 20 / 28, Side * Z),
                    0.8,
                    0.3,
                    Vector3.zAxis
                )
            end

            Cabin.Box(
                Folder,
                "Snow",
                Vector3.new(X + math.sign(X) * 0.5 - 0.4, 25, math.min(Side * Near, Side * 17.5)),
                Vector3.new(X + math.sign(X) * 0.5 + 0.4, 25.35, math.max(Side * Near, Side * 17.5))
            )
        end

        if X > 0 then
            Cabin.Timber(Folder, "Trim", Vector3.new(X, 24.8, 0), Vector3.new(X, 38, 0), 1.6, 0.5, Vector3.zAxis)
        end

        Cabin.Timber(Folder, "Trim", Vector3.new(X, 29.4, -12), Vector3.new(X, 29.4, 12), 0.7, 0.3)
    end

    return Cabin.Finish(Folder)
end