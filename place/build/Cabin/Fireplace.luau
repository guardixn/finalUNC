local ArchCenter: number = 4.59
local ArchRadius: number = 6.41

return function(Cabin: any): string
    local Folder: Folder = Cabin.Start("Fireplace")
    local Rng: Random = Cabin.Random

    local function AddCore(Look: string, Min: Vector3, Max: Vector3): ()
        Cabin.Solid(Cabin.Box(Folder, Look, Min, Max))
    end

    AddCore("Mortar", Vector3.new(-40.5, 4, -8.6), Vector3.new(-33.4, 12.2, -4.2))
    AddCore("Mortar", Vector3.new(-40.5, 4, 4.2), Vector3.new(-33.4, 12.2, 8.6))
    AddCore("Mortar", Vector3.new(-40.5, 4, -4.2), Vector3.new(-33.4, 4.8, 4.2))
    AddCore("Mortar", Vector3.new(-40.5, 4.8, -4.2), Vector3.new(-38.3, 12.2, 4.2))
    AddCore("Mortar", Vector3.new(-38.3, 11.1, -4.2), Vector3.new(-33.4, 12.2, 4.2))
    AddCore("Mortar", Vector3.new(-40.5, 12.2, -4.6), Vector3.new(-35.4, 49.5, 4.6))

    Cabin.Box(Folder, "Brick", Vector3.new(-38.4, 4.9, -4.1), Vector3.new(-38.1, 11.1, 4.1))
    Cabin.Box(Folder, "Brick", Vector3.new(-38.3, 4.7, -4.1), Vector3.new(-33.6, 5, 4.1))

    for _, Side: number in {-1, 1} do
        Cabin.Part(
            Folder,
            "Brick",
            Vector3.new(0.4, 6.2, 5),
            CFrame.lookAt(Vector3.new(-33.6, 8, Side * 4.15), Vector3.new(-38.2, 8, Side * 3.3))
                * CFrame.new(0, 0, -2.3)
        )

        for Row: number = 0, 3 do
            local Wide: number = Row % 2 == 0 and 1.35 or 0.95
            local Block: BasePart = Cabin.Timber(
                Folder,
                "Slab",
                Vector3.new(-34.2, 5.62 + Row * 1.16, Side * (4 + Wide / 2)),
                Vector3.new(-32.95, 5.62 + Row * 1.16, Side * (4 + Wide / 2)),
                Wide,
                1.12
            )
            Block.Orientation += Vector3.new(0, Rng:NextNumber(-1, 1), 0)
        end
    end

    local Plate: BasePart = Cabin.Shape("Plate", function(Parent: Folder)
        local Parts: {BasePart} = {
            Cabin.Box(Parent, "Iron", Vector3.new(-0.12, 0, -1.9), Vector3.new(0.12, 2.4, 1.9)),
            Cabin.Rod(Parent, "Iron", Vector3.new(-0.12, 2.4, 0), Vector3.new(0.12, 2.4, 0), 2.6),
            Cabin.Box(Parent, "Iron", Vector3.new(0, 0.2, -1.7), Vector3.new(0.2, 0.36, 1.7))
        }

        for Index: number = 0, 2 do
            table.insert(
                Parts,
                Cabin.Part(
                    Parent,
                    "Iron",
                    Vector3.new(0.4, 0.16, 1.9),
                    CFrame.new(0.06, 2, 0) * CFrame.Angles(Index * math.pi / 3, 0, 0)
                )
            )
        end

        return Cabin.Join(Parts)
    end)
    Cabin.Stamp(Folder, "Iron", Plate, CFrame.new(-37.95, 5, 0))

    for Index: number = -4, 4 do
        local Angle: number = Index * math.rad(8.7)
        local Long: number = Index == 0 and 1.5 or 1.2
        local Turn: CFrame = CFrame.new(-33.55, ArchCenter, 0) * CFrame.Angles(Angle, 0, 0)
        local From: Vector3 = (Turn * CFrame.new(-0.6, ArchRadius + Long / 2, 0)).Position
        local To: Vector3 = (Turn * CFrame.new(Index == 0 and 0.85 or 0.68, ArchRadius + Long / 2, 0)).Position

        Cabin.Timber(Folder, "Slab", From, To, 1.02, Long, Turn.UpVector)
    end

    Cabin.Timber(Folder, "Slab", Vector3.new(-34.4, 4.86, -5.4), Vector3.new(-34.4, 4.86, 5.4), 3.9, 0.36)

    Cabin.StoneWall(
        Folder,
        Cabin.Face(Vector3.new(-33.45, 4, 9), Vector3.xAxis),
        18,
        8,
        0.52,
        function(X: number, Y: number): boolean
            local Z: number = math.abs(X - 9)

            return Z < 5.1 and Y < 5.7 or Y > 5.2 and Vector2.new(Z, Y + 4 - ArchCenter).Magnitude < ArchRadius + 0.7
        end
    )

    for _, Side: number in {-1, 1} do
        local Out: Vector3 = Vector3.new(0, 0, Side)

        Cabin.StoneWall(Folder, Cabin.Face(Vector3.new(Side == 1 and -40 or -33.2, 4, Side * 8.6), Out), 6.8, 8, 0.55)
        Cabin.StoneWall(
            Folder,
            Cabin.Face(Vector3.new(Side == 1 and -40 or -35.2, 13, Side * 4.6), Out),
            4.8,
            25.6,
            0.76
        )
        Cabin.Timber(
            Folder,
            "Timber",
            Vector3.new(-33.6, 11.6, Side * 7.4),
            Vector3.new(-32.2, 11.6, Side * 7.4),
            0.9,
            0.8
        )
        Cabin.Box(
            Folder,
            "Iron",
            Vector3.new(-32.06, 11.98, Side * 8.6 - 0.22),
            Vector3.new(-31.94, 13.03, Side * 8.6 + 0.22)
        )
        Cabin.Box(
            Folder,
            "Iron",
            Vector3.new(-33, 12.98, Side * 8.6 - 0.22),
            Vector3.new(-31.94, 13.04, Side * 8.6 + 0.22)
        )
        Cabin.Rod(Folder, "Iron", Vector3.new(-32, 12.5, Side * 8.6), Vector3.new(-31.86, 12.5, Side * 8.6), 0.22)
    end

    Cabin.StoneWall(Folder, Cabin.Face(Vector3.new(-35.4, 13, 5), Vector3.xAxis), 10, 28, 0.76)

    AddCore("Timber", Vector3.new(-40, 12.1, -9.6), Vector3.new(-32.5, 12.9, 9.6))
    Cabin.Timber(Folder, "Timber", Vector3.new(-36, 12.47, -9.8), Vector3.new(-36, 12.47, 9.8), 8, 1.06)

    -- A low iron fence on the hearth. The invisible part behind it closes the whole opening
    for Index: number = -7, 7 do
        local Z: number, Tall: boolean = Index * 0.62, Index % 7 == 0
        Cabin.Rod(Folder, "Iron", Vector3.new(-32.9, 5, Z), Vector3.new(-32.9, Tall and 7.1 or 6.75, Z), Tall and 0.2 or 0.09)
        if Tall then
            Cabin.Part(Folder, "Brass", Vector3.new(0.3, 0.3, 0.3), CFrame.new(-32.9, 7.2, Z) * CFrame.Angles(math.pi / 4, 0, math.pi / 4))
        end
    end

    for _, Y: number in {5.3, 6.5} do
        Cabin.Rod(Folder, "Iron", Vector3.new(-32.9, Y, -4.4), Vector3.new(-32.9, Y, 4.4), 0.13)
    end

    Cabin.Solid(Cabin.Box(Folder, "Hidden", Vector3.new(-34.2, 4, -4.6), Vector3.new(-32.7, 11.8, 4.6)))

    return Cabin.Finish(Folder)
end