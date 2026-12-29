type House = {
    Name: string,
    Size: Vector3,
    Rise: number,
    Wall: Color3,
    Trim: Color3
}

return function(Kit: any): string
    local Houses: {House} = {
        {
            Name = "Cottage",
            Size = Vector3.new(1.3, 0.75, 1),
            Rise = 0.6,
            Wall = Kit.Colors.Red,
            Trim = Kit.Colors.Cream
        },
        {
            Name = "Townhouse",
            Size = Vector3.new(0.95, 1.3, 0.95),
            Rise = 0.65,
            Wall = Kit.Colors.Cream,
            Trim = Kit.Colors.Dark
        },
        {
            Name = "Bakery",
            Size = Vector3.new(1.55, 0.95, 1.05),
            Rise = 0.55,
            Wall = Kit.Colors.Kraft,
            Trim = Kit.Colors.Green
        },
        {
            Name = "Lodge",
            Size = Vector3.new(1.2, 1, 1),
            Rise = 0.75,
            Wall = Kit.Colors.Green,
            Trim = Kit.Colors.Cream
        }
    }

    local function MakeVillage(): ()
        for _, v: House in Houses do
            local X: number, Y: number, Z: number = v.Size.X, v.Size.Y, v.Size.Z
            local Slope: number = math.atan(v.Rise / (X / 2))
            local Slab: number = math.sqrt(X * X / 4 + v.Rise * v.Rise) + 0.14

            Kit.Merge(v.Name, "Paint", function(Parent: Folder)
                Kit.Shape(Parent, "Block", "Paint", v.Size, CFrame.new(0, Y / 2, 0), v.Wall)
                for _, Side: number in {-1, 1} do
                    local Gable: CFrame = CFrame.new(Side * X / 4, Y + v.Rise / 2, 0)
                        * CFrame.Angles(0, -Side * math.pi / 2, 0)
                    Kit.Shape(Parent, "Wedge", "Paint", Vector3.new(Z, v.Rise, X / 2), Gable, v.Wall)

                    local Roof: CFrame = CFrame.new(0, Y + v.Rise, 0)
                        * CFrame.Angles(0, 0, -Side * Slope)
                        * CFrame.new(Side * (Slab / 2 - 0.03), 0, 0)
                    Kit.Shape(
                        Parent,
                        "Block",
                        "Paint",
                        Vector3.new(Slab, 0.06, Z + 0.2),
                        Roof * CFrame.new(0, 0.01, 0),
                        Kit.Colors.Dark
                    )
                    Kit.Shape(
                        Parent,
                        "Block",
                        "Paint",
                        Vector3.new(Slab - 0.03, 0.12, Z + 0.24),
                        Roof * CFrame.new(0, 0.09, 0),
                        Kit.Colors.Snow
                    )
                    Kit.Shape(
                        Parent,
                        "Block",
                        "Paint",
                        Vector3.new(0.07, Y, 0.07),
                        CFrame.new(Side * X / 2, Y / 2, -Z / 2),
                        v.Trim
                    )
                end
                Kit.Shape(
                    Parent,
                    "Block",
                    "Paint",
                    Vector3.new(0.18, 0.5, 0.2),
                    CFrame.new(X * 0.27, Y + v.Rise * 0.8, Z * 0.2),
                    Color3.fromRGB(116, 62, 48)
                )
                Kit.Shape(
                    Parent,
                    "Block",
                    "Paint",
                    Vector3.new(0.24, 0.08, 0.26),
                    CFrame.new(X * 0.27, Y + v.Rise * 0.8 + 0.28, Z * 0.2),
                    Kit.Colors.Snow
                )
                Kit.Shape(
                    Parent,
                    "Block",
                    "Paint",
                    Vector3.new(0.26, 0.42, 0.06),
                    CFrame.new(0, 0.21, -Z / 2),
                    Kit.Colors.Dark
                )
                Kit.Shape(
                    Parent,
                    "Block",
                    "Paint",
                    Vector3.new(0.4, 0.05, 0.16),
                    CFrame.new(0, 0.47, -Z / 2 - 0.05),
                    Kit.Colors.Snow
                )
                for _, Side: number in {-1, 1} do
                    for Floor: number = 0, Y > 1.2 and 1 or 0 do
                        Kit.Shape(
                            Parent,
                            "Block",
                            "Paint",
                            Vector3.new(0.28, 0.32, 0.05),
                            CFrame.new(Side * X * 0.31, 0.42 + Floor * 0.5, -Z / 2),
                            v.Trim
                        )
                    end
                end
            end)

            Kit.Merge(`{v.Name}Glow`, "Glow", function(Parent: Folder)
                Kit.Shape(
                    Parent,
                    "Block",
                    "Glow",
                    Vector3.new(0.17, 0.17, 0.06),
                    CFrame.new(0, Y + v.Rise * 0.3, -Z / 2)
                )
                for _, Side: number in {-1, 1} do
                    Kit.Shape(Parent, "Block", "Glow", Vector3.new(0.05, 0.24, 0.24), CFrame.new(Side * X / 2, 0.45, 0))
                    for Floor: number = 0, Y > 1.2 and 1 or 0 do
                        for _, Pane: number in {-0.05, 0.05} do
                            Kit.Shape(
                                Parent,
                                "Block",
                                "Glow",
                                Vector3.new(0.08, 0.24, 0.08),
                                CFrame.new(Side * X * 0.31 + Pane, 0.42 + Floor * 0.5, -Z / 2)
                            )
                        end
                    end
                end
            end)
        end

        Kit.Merge("Clock", "Paint", function(Parent: Folder)
            Kit.Shape(Parent, "Block", "Paint", Vector3.new(0.7, 1.9, 0.7), CFrame.new(0, 0.95, 0), Kit.Colors.Kraft)
            Kit.Shape(Parent, "Block", "Paint", Vector3.new(0.86, 0.1, 0.86), CFrame.new(0, 1.9, 0), Kit.Colors.Snow)
            Kit.Shape(
                Parent,
                "Block",
                "Paint",
                Vector3.new(0.24, 0.42, 0.06),
                CFrame.new(0, 0.21, -0.35),
                Kit.Colors.Dark
            )
            for Corner: number = 0, 3 do
                local Turn: CFrame = CFrame.new(0, 2.35, 0) * CFrame.Angles(0, Corner * math.pi / 2, 0)
                Kit.Shape(
                    Parent,
                    "CornerWedge",
                    "Paint",
                    Vector3.new(0.42, 0.85, 0.42),
                    Turn * CFrame.new(-0.21, 0, 0.21),
                    Kit.Colors.Green
                )
            end
            Kit.Shape(Parent, "Ball", "Paint", Vector3.one * 0.14, CFrame.new(0, 2.8, 0), Kit.Colors.Gold)
            Kit.Shape(
                Parent,
                "Block",
                "Paint",
                Vector3.new(0.03, 0.17, 0.08),
                CFrame.new(0, 1.55, -0.38),
                Kit.Colors.Dark
            )
            Kit.Shape(
                Parent,
                "Block",
                "Paint",
                Vector3.new(0.13, 0.03, 0.08),
                CFrame.new(0.05, 1.48, -0.38),
                Kit.Colors.Dark
            )
        end)

        Kit.Merge("Lamp", "Paint", function(Parent: Folder)
            Kit.Shape(
                Parent,
                "Cylinder",
                "Paint",
                Vector3.new(0.7, 0.05, 0.05),
                CFrame.new(0, 0.35, 0) * CFrame.Angles(0, 0, math.pi / 2),
                Kit.Colors.Dark
            )
            Kit.Shape(Parent, "Block", "Paint", Vector3.new(0.18, 0.05, 0.18), CFrame.new(0, 0.86, 0), Kit.Colors.Dark)
        end)
    end

    local function Rest(Parent: Folder, Name: string, CF: CFrame, Color: Color3?): ()
        Kit.Stamp(Parent, Name, CF * CFrame.new(Kit.Templates[Name].Position), nil, Color)
    end

    MakeVillage()

    local Village: Folder = Kit.Start("Village")
    local Origin: CFrame = CFrame.new(-8.6, 6.4, -25) * CFrame.Angles(0, math.pi, 0)

    Kit.Shape(
        Village,
        "Block",
        "Wood",
        Vector3.new(10.4, 0.24, 2.5),
        Origin * CFrame.new(0, -0.12, 0),
        Kit.Colors.Kraft
    )
    Kit.Shape(Village, "Block", "Snow", Vector3.new(10, 0.12, 2.2), Origin * CFrame.new(0, 0.05, 0))
    for _, X: number in {-4, 0, 4} do
        Kit.Shape(
            Village,
            "Wedge",
            "Wood",
            Vector3.new(0.3, 0.9, 1.8),
            Origin * CFrame.new(X, -0.69, 0.3) * CFrame.Angles(0, 0, math.pi),
            Kit.Colors.Kraft
        )
    end

    local Ground: CFrame = Origin * CFrame.new(0, 0.1, 0)
    local Spots: {{Name: string, X: number, Z: number, Turn: number}} = {
        {Name = "Bakery", X = -4, Z = 0.35, Turn = 0.12},
        {Name = "Townhouse", X = -2.55, Z = 0.45, Turn = 0},
        {Name = "Cottage", X = -1.2, Z = 0.4, Turn = -0.1},
        {Name = "Lodge", X = 1.5, Z = 0.4, Turn = 0.08},
        {Name = "Townhouse", X = 2.8, Z = 0.45, Turn = -0.05},
        {Name = "Cottage", X = 4.15, Z = 0.3, Turn = -0.2}
    }
    for _, v: {Name: string, X: number, Z: number, Turn: number} in Spots do
        local Spot: CFrame = Ground * CFrame.new(v.X, 0, v.Z) * CFrame.Angles(0, v.Turn, 0)
        Rest(Village, v.Name, Spot)
        Rest(Village, `{v.Name}Glow`, Spot, Kit.Colors.Warm)
    end

    Rest(Village, "Clock", Ground * CFrame.new(0.2, 0, 0.45))
    Kit.Shape(
        Village,
        "Cylinder",
        "Glow",
        Vector3.new(0.05, 0.42, 0.42),
        Ground * CFrame.new(0.2, 1.52, 0.1) * CFrame.Angles(0, math.pi / 2, 0),
        Kit.Colors.Cream
    )
    Kit.Shape(
        Village,
        "Cylinder",
        "Ball",
        Vector3.new(0.04, 1.2, 1.2),
        Ground * CFrame.new(1.2, 0.02, -0.5) * CFrame.Angles(0, 0, math.pi / 2),
        Color3.fromRGB(150, 178, 200)
    )

    for _, v: Vector3 in
        {
            Vector3.new(-4.75, 0.7, -0.4),
            Vector3.new(-3.25, 0.5, -0.65),
            Vector3.new(-1.9, 0.85, 0.75),
            Vector3.new(-0.5, 0.95, 0.8),
            Vector3.new(0.95, 0.8, 0.8),
            Vector3.new(2.15, 1, 0.8),
            Vector3.new(3.5, 0.55, -0.7),
            Vector3.new(4.8, 0.8, -0.3)
        }
    do
        Kit.Stamp(Village, "Sprig", Ground * CFrame.new(v.X, v.Y / 2 - 0.05, v.Z), Vector3.new(0.6, 1, 0.6) * v.Y)
    end
    for _, Spot: Vector3 in
        {
            Vector3.new(-2.3, 0, -0.75),
            Vector3.new(-0.3, 0, -0.6),
            Vector3.new(2.5, 0, -0.6),
            Vector3.new(4.2, 0, -0.85)
        }
    do
        Rest(Village, "Lamp", Ground * CFrame.new(Spot))
        Kit.Bulb(Village, (Ground * CFrame.new(Spot + Vector3.new(0, 0.77, 0))).Position, 0.8)
    end
    Kit.Solids.Fuse(Village)

    return Kit.Finish(Village)
end