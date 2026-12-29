local Trusses: {number} = {-30, -20, -10, 0, 10, 20, 30}
local Eave: number = 33 / math.cos(math.atan(20 / 28))

return function(Cabin: any): string
    local Folder: Folder = Cabin.Start("Roof")
    local Outside: Folder = Cabin.Start("RoofSnow")
    local Rng: Random = Cabin.Random

    local function At(Side: number, X: number, Down: number, Lift: number): Vector3
        return Cabin.GetRoof(Side, X, Down, Lift).Position
    end

    local function MakePlate(Key: string, Wide: number, High: number): BasePart
        return Cabin.Shape(Key, function(Parent: Folder)
            local Parts: {BasePart} = {
                Cabin.Part(Parent, "Iron", Vector3.new(0.14, High, Wide), CFrame.identity),
                Cabin.Part(Parent, "Iron", Vector3.new(0.4, 0.3, 0.3), CFrame.Angles(math.pi / 4, 0, 0))
            }

            for _, Y: number in {-1, 1} do
                for _, Z: number in {-1, 1} do
                    local Spot: CFrame = CFrame.new(0, Y * (High / 2 - 0.24), Z * (Wide / 2 - 0.24))
                    table.insert(Parts, Cabin.Part(Parent, "Iron", Vector3.new(0.34, 0.22, 0.22), Spot))
                end
            end

            return Cabin.Join(Parts)
        end)
    end

    local Square: BasePart = MakePlate("PlateSquare", 1.7, 1.7)
    local Long: BasePart = MakePlate("PlateLong", 2.8, 0.9)

    local function AddPlates(Plate: BasePart, X: number, Half: number, Turn: CFrame): ()
        for _, Side: number in {-1, 1} do
            local Face: CFrame = CFrame.new(X + Side * (Half + 0.05), 0, 0)
            Cabin.Stamp(Folder, "Iron", Plate, Face * Turn * CFrame.Angles(0, Side == 1 and 0 or math.pi, 0)).CastShadow =
                false
        end
    end

    for _, X: number in Trusses do
        local Open: boolean = X >= 20

        for _, Side: number in {-1, 1} do
            Cabin.Timber(Folder, "Timber", At(Side, X, 0.9, -1.75), At(Side, X, 32.6, -1.75), 0.95, 1.3)
            AddPlates(
                Long,
                X,
                0.48,
                CFrame.new(0, At(Side, X, 2, -1.75).Y, At(Side, X, 2, -1.75).Z)
                    * CFrame.Angles(Side * Cabin.Slope, 0, 0)
            )
        end

        if Open then
            Cabin.Timber(Folder, "Timber", Vector3.new(X, 30.6, -13.4), Vector3.new(X, 30.6, 13.4), 0.9, 1.1)
            Cabin.Timber(Folder, "Timber", Vector3.new(X, 31, 0), Vector3.new(X, 40, 0), 0.8, 0.8)
            AddPlates(Square, X, 0.45, CFrame.new(0, 30.8, 0))

            for _, Side: number in {-1, 1} do
                Cabin.Timber(
                    Folder,
                    "Timber",
                    Vector3.new(X, 30.4, Side * 7),
                    Vector3.new(X, At(Side, X, 20, -1.9).Y - 1.6, At(Side, X, 20, -1.9).Z + Side * 2.4),
                    0.6,
                    0.7
                )
                Cabin.Timber(
                    Folder,
                    "Timber",
                    Vector3.new(X, 20.6, Side * 25.6),
                    Vector3.new(X, At(Side, X, 26, -2.2).Y, At(Side, X, 26, -2.2).Z),
                    0.7,
                    0.7
                )
                AddPlates(Long, X, 0.48, CFrame.new(0, 30.5, Side * 12.6))
            end
        else
            Cabin.Timber(Folder, "Timber", Vector3.new(X, 22.75, -26.6), Vector3.new(X, 22.75, 26.6), 1.15, 1.45)
            Cabin.Timber(Folder, "Timber", Vector3.new(X, 23.2, 0), Vector3.new(X, 40, 0), 0.95, 0.95)
            AddPlates(Square, X, 0.58, CFrame.new(0, 23, 0))

            for _, Side: number in {-1, 1} do
                local Top: Vector3 = At(Side, X, 17.5, -2.3)

                Cabin.Timber(Folder, "Timber", Vector3.new(X, 23.8, Side * 0.5), Top, 0.7, 0.8)
                Cabin.Timber(
                    Folder,
                    "Timber",
                    Vector3.new(X, 23.2, Top.Z),
                    Vector3.new(X, Top.Y + 0.4, Top.Z),
                    0.6,
                    0.6
                )
                Cabin.Timber(
                    Folder,
                    "Timber",
                    Vector3.new(X, 19.4, Side * 25.8),
                    Vector3.new(X, 22.4, Side * 22.8),
                    0.7,
                    0.8
                )
                AddPlates(Long, X, 0.58, CFrame.new(0, 22.85, Side * 23.6))
                AddPlates(Long, X, 0.48, CFrame.new(0, Top.Y + 0.5, Top.Z) * CFrame.Angles(Side * Cabin.Slope, 0, 0))
            end
        end
    end

    for _, X: number in {-39.6, 39.6} do
        for _, Side: number in {-1, 1} do
            Cabin.Timber(Folder, "Timber", At(Side, X, 0.4, -0.65), At(Side, X, 32.6, -0.65), 0.8, 1.2)
        end
    end

    local Ends: {number} = {-46.6, -30, -10, 10, 30, 46.6}

    for Index: number = 1, 5 do
        Cabin.Rod(Folder, "Timber", Vector3.new(Ends[Index], 40.9, 0), Vector3.new(Ends[Index + 1], 40.9, 0), 1.3)

        for _, Side: number in {-1, 1} do
            for _, Down: number in {11.5, 23} do
                Cabin.Rod(
                    Folder,
                    "Timber",
                    At(Side, Ends[Index], Down, -0.6),
                    At(Side, Ends[Index + 1], Down, -0.6),
                    1.05
                )
            end
        end
    end

    local Breaks: {{number}} = {{-47, -30, -10, 10, 30, 47}, {-47, -20, 0, 20, 47}}
    local Rows: number = 20
    local Wide: number = Eave / Rows

    for _, Side: number in {-1, 1} do
        Cabin.Solid(Cabin.Part(Folder, "Gap", Vector3.new(94, 0.9, Eave), Cabin.GetRoof(Side, 0, Eave / 2, 0.75)))

        for Row: number = 0, Rows - 1 do
            local Line: {number} = Breaks[Row % 2 + 1]

            for Index: number = 1, #Line - 1 do
                local Size: Vector3 = Vector3.new(Line[Index + 1] - Line[Index] - 0.05, 0.3, Wide - 0.07)
                Cabin.Part(
                    Folder,
                    "Ceiling",
                    Size,
                    Cabin.GetRoof(
                        Side,
                        (Line[Index] + Line[Index + 1]) / 2,
                        (Row + 0.5) * Wide,
                        0.15 + Rng:NextNumber(0, 0.04)
                    )
                ).CastShadow =
                    false
            end
        end

        Cabin.Box(
            Outside,
            "Trim",
            Vector3.new(-47.2, 17.6, Side * 33.1 - 0.15),
            Vector3.new(47.2, 18.9, Side * 33.1 + 0.15)
        )
        Cabin.Part(Outside, "Snow", Vector3.new(95, 1.5, Eave + 0.4), Cabin.GetRoof(Side, 0, Eave / 2 + 0.2, 1.9))
        Cabin.Rod(Outside, "Snow", At(Side, -47.5, Eave + 0.4, 1.75), At(Side, 47.5, Eave + 0.4, 1.75), 1.8)

        for _, X: number in {-47.2, 47.2} do
            Cabin.Part(Outside, "Trim", Vector3.new(0.35, 1.5, Eave), Cabin.GetRoof(Side, X, Eave / 2, 0.55))
            Cabin.Rod(Outside, "Snow", At(Side, X, -0.4, 1.85), At(Side, X, Eave + 0.4, 1.85), 1.7)
        end

        local X: number = -46

        while X < 46 do
            local Size: Vector3 = Vector3.new(Rng:NextNumber(2.2, 4.4), Rng:NextNumber(1, 2.6), 0.5)
            if Side == -1 or math.abs(math.abs(X) - 31) < 9 then
                Cabin.Mesh(Outside, "Ice", "Icicles", Size, CFrame.new(X + Size.X / 2, 17.9 - Size.Y / 2, Side * 33.35))
            end
            X += Size.X + Rng:NextNumber(-0.3, 1.6)
        end
    end

    Cabin.Rod(Outside, "Snow", Vector3.new(-47.8, 43.5, 0), Vector3.new(47.8, 43.5, 0), 2.6)

    return `{Cabin.Finish(Folder)}, snow {Cabin.Finish(Outside)}`
end