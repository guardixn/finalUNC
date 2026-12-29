return function(Kit: any): ()
    local Root: Folder = Kit.Area("Entry", false)
    local Wall: CFrame = CFrame.new(-39.5, Kit.Floor, -21.4) * CFrame.Angles(0, -math.pi / 2, 0)

    local function CoatRack(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "CoatRack")
        Kit.Rounded(Group, "Board", "Oak", Vector3.new(7.6, 0.8, 0.24), CF * CFrame.new(0, 6.9, 0.3), 0.06)
        Kit.Rounded(Group, "Shelf", "Oak", Vector3.new(7.8, 0.2, 1.3), CF * CFrame.new(0, 7.5, -0.15), 0.06)
        for _, X: number in {-3.3, 0, 3.3} do
            Kit.Merge(Group, "Bracket", "Walnut", {
                {Size = Vector3.new(0.2, 0.9, 0.2), Frame = CFrame.new(0, -0.45, 0.42)},
                {Size = Vector3.new(0.2, 0.2, 1), Frame = CFrame.new(0, -0.1, 0)},
                {
                    Size = Vector3.new(0.16, 0.18, 1),
                    Frame = CFrame.new(0, -0.42, 0.06) * CFrame.Angles(math.rad(42), 0, 0)
                }
            }, CF * CFrame.new(X, 7.4, -0.14), "RackBracket")
        end

        for Index = 0, 5 do
            local Peg: CFrame = CF * CFrame.new(-3.1 + Index * 1.24, 6.82, 0.2)
            Kit.Turned(
                Group,
                "Peg",
                "Brass",
                {{0.3, 0}, {0.3, 0.05}, {0.12, 0.08}, {0.12, 0.4}, {0.26, 0.44}, {0.26, 0.52}},
                Peg * CFrame.Angles(-math.pi / 2, 0, 0)
            )
        end
    end

    local function Bench(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Bench")
        local Frame: {any} = {{Size = Vector3.new(6.4, 0.16, 1.5), Frame = CFrame.new(0, 0.5, 0)}}
        for _, X: number in {-3.1, 0, 3.1} do
            table.insert(Frame, {Size = Vector3.new(0.24, 1.9, 1.5), Frame = CFrame.new(X, 0.95, 0)})
        end

        Kit.Merge(Group, "Frame", "Walnut", Frame, CF, "EntryBench")
        Kit.Rounded(Group, "Top", "Oak", Vector3.new(6.8, 0.2, 1.8), CF * CFrame.new(0, 1.96, 0), 0.07)
        Kit.Rounded(Group, "Cushion", "Forest", Vector3.new(6.4, 0.34, 1.6), CF * CFrame.new(0, 2.2, 0), 0.15)
        Kit.Slippers(Group, CF * CFrame.new(-1.6, 0.6, -0.1) * CFrame.Angles(0, 0.1, 0))
        Kit.Mesh(Group, "Beanie", "Beanie", 0.85, CF * CFrame.new(1.2, 0.6, 0))
        Kit.Solid(Group, Vector3.new(6.6, 1.9, 1.7), CF * CFrame.new(0, 0.95, 0))
        Kit.Seat(Group, CF * CFrame.new(-1.7, 2.34, -0.1))
        Kit.Seat(Group, CF * CFrame.new(1.7, 2.34, -0.1))
    end

    local function Mat(Name: string, Size: Vector3, CF: CFrame, LookName: string): ()
        local Group: Model = Kit.Group(Root, Name)
        local Lines: {any} = {}
        for _, Side: number in {-1, 1} do
            table.insert(Lines, {
                Size = Vector3.new(Size.X - 0.5, 0.05, 0.16),
                Frame = CFrame.new(0, Size.Y, Side * (Size.Z / 2 - 0.35))
            })
            table.insert(Lines, {
                Size = Vector3.new(0.16, 0.05, Size.Z - 0.54),
                Frame = CFrame.new(Side * (Size.X / 2 - 0.35), Size.Y, 0)
            })
        end

        Kit.Rounded(Group, "Mat", LookName, Size, CF * CFrame.new(0, Size.Y / 2, 0), Size.Y / 2 - 0.01)
        Kit.Merge(Group, "Lines", "Cream", Lines, CF, `Mat {Size}`)
    end

    local function Ski(Parent: Instance, CF: CFrame): ()
        Kit.Rounded(Parent, "Ski", "Wine", Vector3.new(0.46, 8.6, 0.14), CF, 0.06, Color3.fromRGB(132, 44, 36)).Material =
            Enum.Material.Wood
        Kit.Rounded(Parent, "SkiLine", "Pine", Vector3.new(0.14, 7.9, 0.16), CF, 0.05)
        Kit.Rounded(
            Parent,
            "SkiTip",
            "Wine",
            Vector3.new(0.46, 0.8, 0.13),
            CF * CFrame.new(0, 4.56, -0.12) * CFrame.Angles(math.rad(20), 0, 0),
            0.06,
            Color3.fromRGB(132, 44, 36)
        ).Material =
            Enum.Material.Wood
        Kit.Rounded(Parent, "Binding", "Iron", Vector3.new(0.54, 0.7, 0.2), CF * CFrame.new(0, -0.3, -0.12), 0.05)
        Kit.Rounded(Parent, "Strap", "Cognac", Vector3.new(0.6, 0.18, 0.44), CF * CFrame.new(0, 0, -0.2), 0.07)
    end

    local function Pole(Parent: Instance, CF: CFrame): ()
        Kit.Tube(Parent, "Pole", "Pine", 7, 0.13, CF)
        Kit.Tube(Parent, "Grip", "Cognac", 0.8, 0.2, CF * CFrame.new(0, 3.4, 0))
        Kit.Turned(Parent, "Basket", "Cognac", {{0.7, 0}, {0.74, 0.04}, {0.7, 0.08}}, CF * CFrame.new(0, -3, 0))
        Kit.Turned(Parent, "PoleTip", "Iron", {{0.03, 0}, {0.13, 0.3}}, CF * CFrame.new(0, -3.76, 0))
    end

    CoatRack(Wall)
    Bench(Wall * CFrame.new(0, 0, -0.5))
    Mat("BootMat", Vector3.new(4.6, 0.12, 2.2), Wall * CFrame.new(0.4, 0, -2.8), "Forest")
    Kit.Mesh(Root, "Boots", "Boots", 1, Wall * CFrame.new(-0.7, 0.12, -2.8) * CFrame.Angles(0, 0.2, 0))
    Kit.Mesh(
        Root,
        "Boots",
        "Boots",
        0.84,
        Wall * CFrame.new(1.4, 0.12, -2.7) * CFrame.Angles(0, -0.3, 0),
        nil,
        Color3.fromRGB(160, 140, 140)
    )
    Mat("DoorMat", Vector3.new(6.4, 0.14, 3.2), CFrame.new(-26, Kit.Floor, -23.6), "Wine")

    Kit.Mesh(Root, "Coat", "Coat", Vector3.new(2, 3.7, 1), Wall * CFrame.new(-3.1, 3, -0.3))
    Kit.Mesh(Root, "ParkaCoat", "ParkaCoat", Vector3.new(2, 3.9, 1), Wall * CFrame.new(-0.62, 2.8, -0.3))
    Kit.Mesh(Root, "Scarf", "Scarf", Vector3.new(0.9, 3.4, 0.5), Wall * CFrame.new(1.86, 3.4, -0.2))
    Kit.Mesh(
        Root,
        "Scarf",
        "Scarf",
        Vector3.new(0.9, 3, 0.5),
        Wall * CFrame.new(0.62, 3.8, -0.2),
        nil,
        Color3.fromRGB(190, 96, 90)
    )
    Kit.Mesh(Root, "Beanie", "Beanie", 0.85, Wall * CFrame.new(3.1, 6.2, -0.35))
    Kit.Mesh(Root, "Beanie", "Beanie", 0.95, Wall * CFrame.new(-2.7, 7.6, -0.2), nil, Color3.fromRGB(150, 190, 160))
    Kit.Mesh(Root, "FoldedBlanket", "FoldedBlanket", 0.7, Wall * CFrame.new(-0.4, 7.6, -0.2))
    Kit.Mesh(Root, "Lantern", "Lantern", 0.9, Wall * CFrame.new(2.6, 7.6, -0.2))

    local Skis: Model = Kit.Group(Root, "Skis")
    local Cross: CFrame = Wall * CFrame.new(0, 14.4, 0.2)
    Ski(Skis, Cross * CFrame.Angles(0, 0, math.rad(24)))
    Ski(Skis, Cross * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, 0, math.rad(-24)))
    Pole(Skis, Cross * CFrame.new(-2.7, 0, 0) * CFrame.Angles(0, 0, math.rad(6)))
    Pole(Skis, Cross * CFrame.new(2.7, 0, 0) * CFrame.Angles(0, 0, math.rad(-6)))

    local Shoes: CFrame = CFrame.new(-39.5, 14.6, -13.2) * CFrame.Angles(0, -math.pi / 2, 0)
    Kit.Mesh(Root, "Snowshoe", "Snowshoe", 0.95, Shoes * CFrame.new(-1, 0, 0) * CFrame.Angles(0, 0, math.rad(12)))
    Kit.Mesh(Root, "Snowshoe", "Snowshoe", 0.95, Shoes * CFrame.new(1, 0, -0.1) * CFrame.Angles(0, 0, math.rad(-12)))

    Kit.Finish(Root)
end