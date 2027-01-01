return function(Kit: any): ()
    local Root: Folder = Kit.Area("Media", false)

    local function Console(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Console")
        local Slats: {any} = {}
        for Index = -10, 10 do
            table.insert(Slats, {Size = Vector3.new(0.13, 1.7, 0.1), Frame = CFrame.new(Index * 0.2, 0, 0)})
        end

        Kit.Rounded(Group, "Top", "Oak", Vector3.new(16.6, 0.26, 2.7), CF * CFrame.new(0, 2.74, 0), 0.08)
        Kit.Rounded(Group, "Body", "Walnut", Vector3.new(16.2, 2.1, 2.4), CF * CFrame.new(0, 1.6, 0.05), 0.06)
        Kit.Block(
            Group,
            "Niche",
            "Dark",
            Vector3.new(4.9, 1.7, 0.06),
            CF * CFrame.new(0, 1.6, -1.16),
            Color3.fromRGB(30, 20, 15)
        )
        Kit.Block(Group, "NicheShelf", "Oak", Vector3.new(4.9, 0.12, 0.1), CF * CFrame.new(0, 1.62, -1.2))
        for _, X: number in {-7.4, -2.8, 2.8, 7.4} do
            Kit.Turned(Group, "Leg", "Oak", {{0.26, 0}, {0.46, 0.55}}, CF * CFrame.new(X, 0, -0.85))
            Kit.Turned(Group, "Leg", "Oak", {{0.26, 0}, {0.46, 0.55}}, CF * CFrame.new(X, 0, 0.85))
        end

        for _, X: number in {-5.3, 5.3} do
            Kit.Rounded(
                Group,
                "DoorFrame",
                "Walnut",
                Vector3.new(4.9, 1.96, 0.1),
                CF * CFrame.new(X, 1.6, -1.16),
                0.04,
                Color3.fromRGB(70, 43, 28)
            )
            Kit.Merge(Group, "Slats", "Oak", Slats, CF * CFrame.new(X, 1.6, -1.24), "ConsoleSlats")
            Kit.Ball(Group, "Knob", "Brass", 0.18, CF * CFrame.new(X - math.sign(X) * 2.3, 1.6, -1.3))
        end

        Kit.Solid(Group, Vector3.new(16.4, 2.88, 2.6), CF * CFrame.new(0, 1.44, 0))
        Kit.Mesh(Group, "Ivy", "Ivy", 0.62, CF * CFrame.new(-7.4, 2.87, 0.1))
        Kit.Mesh(Group, "Books", "BookStack", 0.8, CF * CFrame.new(-5.2, 2.87, -0.1) * CFrame.Angles(0, 0.3, 0))
        for Index: number, Height: number in {0.8, 0.5, 0.65} do
            local Candle: CFrame = CF * CFrame.new(-3.4 + Index * 0.52, 2.87, -0.3 + Index % 2 * 0.3)
            Kit.Turned(Group, "Candle", "Wax", {{0.36, 0}, {0.36, Height - 0.03}, {0.28, Height}}, Candle)
            Kit.Turned(
                Group,
                "Flame",
                "Glow",
                {{0.03, 0}, {0.11, 0.08}, {0.09, 0.15}, {0.02, 0.3}},
                Candle * CFrame.new(0, Height + 0.05, 0)
            )
        end
    end

    local function RecordPlayer(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "RecordPlayer")
        Kit.Rounded(
            Group,
            "Case",
            "Walnut",
            Vector3.new(2, 0.42, 1.6),
            CF * CFrame.new(0, 0.21, 0),
            0.07,
            Color3.fromRGB(120, 76, 46)
        )
        Kit.Tube(Group, "Platter", "Iron", 0.08, 1.4, CF * CFrame.new(-0.2, 0.46, 0))
        Kit.Tube(Group, "Record", "Black", 0.04, 1.3, CF * CFrame.new(-0.2, 0.52, 0)).Reflectance = 0.08
        Kit.Tube(Group, "Label", "Wine", 0.05, 0.42, CF * CFrame.new(-0.2, 0.525, 0))
        Kit.Tube(Group, "Pivot", "Brass", 0.26, 0.22, CF * CFrame.new(0.76, 0.54, 0.5))
        Kit.Rod(
            Group,
            "Arm",
            "Brass",
            (CF * CFrame.new(0.76, 0.66, 0.5)).Position,
            (CF * CFrame.new(0.3, 0.6, -0.36)).Position,
            0.06
        )
        Kit.Rounded(
            Group,
            "Head",
            "Black",
            Vector3.new(0.12, 0.1, 0.24),
            CF * CFrame.new(0.29, 0.59, -0.42) * CFrame.Angles(0, 0.5, 0),
            0.03
        )
        Kit.Tube(Group, "Dial", "Brass", 0.1, 0.2, CF * CFrame.new(0.78, 0.46, -0.52))
    end

    local function Speaker(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Speaker")
        Kit.Rounded(
            Group,
            "Case",
            "Walnut",
            Vector3.new(1.8, 4.3, 1.6),
            CF * CFrame.new(0, 2.45, 0),
            0.1,
            Color3.fromRGB(112, 70, 44)
        )
        Kit.Rounded(Group, "Face", "Black", Vector3.new(1.56, 4.04, 0.12), CF * CFrame.new(0, 2.45, -0.8), 0.05)
        for _, Driver: Vector3 in {Vector3.new(0, 3.9, 0.6), Vector3.new(0, 2.9, 1), Vector3.new(0, 1.5, 1.3)} do
            local Cone: CFrame = CF * CFrame.new(0, Driver.Y, -0.86) * CFrame.Angles(-math.pi / 2, 0, 0)
            Kit.Turned(Group, "Rim", "Brass", {{Driver.Z, 0}, {Driver.Z * 0.92, 0.07}}, Cone)
            Kit.Turned(Group, "Cone", "Iron", {{Driver.Z * 0.84, 0.06}, {Driver.Z * 0.3, 0.09}}, Cone)
            Kit.Ball(Group, "Cap", "Black", Driver.Z * 0.34, Cone * CFrame.new(0, 0.05, 0))
        end

        for _, X: number in {-0.7, 0.7} do
            Kit.Turned(Group, "Foot", "Brass", {{0.14, 0}, {0.26, 0.3}}, CF * CFrame.new(X, 0, -0.55))
            Kit.Turned(Group, "Foot", "Brass", {{0.14, 0}, {0.26, 0.3}}, CF * CFrame.new(X, 0, 0.55))
        end

        Kit.Solid(Group, Vector3.new(1.8, 4.6, 1.6), CF * CFrame.new(0, 2.3, 0))
    end

    local function BeanBag(CF: CFrame, Tint: Color3?): ()
        local Group: Model = Kit.Group(Root, "BeanBag")
        Kit.Mesh(Group, "Body", "BeanBag", 1.08, CF, nil, Tint)
        Kit.Seat(Group, CF * CFrame.new(0, 1.75, -0.95))
        Kit.Solid(Group, Vector3.new(3.4, 1.4, 3.4), CF * CFrame.new(0, 0.7, 0))
    end

    local function RoundRug(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Rug")
        local Petals: {any}, Fringe: {any} = {}, {}
        for Index = 0, 11 do
            local Turn: CFrame = CFrame.Angles(0, Index * math.pi / 6, 0)
            table.insert(Petals, {
                Size = Vector3.new(1.05, 0.2, 1.05),
                Frame = Turn * CFrame.new(0, 0.12, -3.5) * CFrame.Angles(0, math.pi / 4, 0)
            })
            table.insert(Petals, {Size = Vector3.new(0.3, 0.2, 1.5), Frame = Turn * CFrame.new(0, 0.12, -1.7)})
        end

        for Index = 0, 71 do
            table.insert(Fringe, {
                Size = Vector3.new(0.13, 0.07, 0.5),
                Frame = CFrame.Angles(0, Index * math.pi / 36, 0)
                    * CFrame.new(0, 0.05, -5.42)
                    * CFrame.Angles(0, math.sin(Index * 2.4) * 0.25, 0)
            })
        end

        for Index: number, Ring: {any} in
            {
                {10.6, "Forest"},
                {9.6, "Cream"},
                {9, "Forest"},
                {5.6, "Cream"},
                {5, "Wine"}
            }
        do
            Kit.Tube(Group, "Ring", Ring[2], 0.1 + Index * 0.025, Ring[1], CF * CFrame.new(0, 0.05 + Index * 0.0125, 0))
        end

        Kit.Merge(Group, "Petals", "Cream", Petals, CF, "RugPetals")
        Kit.Merge(Group, "Fringe", "Cream", Fringe, CF, "RugRoundFringe")
    end

    local function SnackTable(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "SnackTable")
        Kit.Turned(Group, "Top", "Oak", {{3.2, 1.5}, {3.4, 1.56}, {3.4, 1.7}, {3.3, 1.76}}, CF)
        for Index = 0, 2 do
            local Turn: CFrame = CF * CFrame.Angles(0, Index * math.pi * 2 / 3, 0)
            Kit.Rod(
                Group,
                "Leg",
                "Walnut",
                (Turn * CFrame.new(0, 0, -1.3)).Position,
                (Turn * CFrame.new(0, 1.52, -0.8)).Position,
                0.26
            )
        end

        Kit.Turned(
            Group,
            "Bowl",
            "Wine",
            {{0.6, 1.76}, {1.3, 2.2}, {1.36, 2.24}},
            CF * CFrame.new(-0.6, 0, 0.2)
        ).Material =
            Enum.Material.SmoothPlastic
        for Index = 1, 14 do
            local Angle: number, Reach: number = Index * 2.4, math.sqrt(Index / 14) * 0.5
            Kit.Ball(
                Group,
                "Popcorn",
                "Wax",
                0.26,
                CF * CFrame.new(-0.6 + math.cos(Angle) * Reach, 2.36 - Reach * 0.24, 0.2 + math.sin(Angle) * Reach),
                Color3.fromRGB(246, 230, 184)
            )
        end

        Kit.Mesh(Group, "Mug", "Mug", 0.95, CF * CFrame.new(0.9, 1.76, -0.4))
        Kit.Mesh(Group, "Mug", "Mug", 0.95, CF * CFrame.new(0.6, 1.76, 0.9) * CFrame.Angles(0, 2, 0))
        Kit.Rounded(
            Group,
            "Remote",
            "Black",
            Vector3.new(0.3, 0.1, 0.9),
            CF * CFrame.new(0, 1.81, -1) * CFrame.Angles(0, 0.6, 0),
            0.04
        )
        Kit.Solid(Group, Vector3.new(3, 1.76, 3), CF * CFrame.new(0, 0.88, 0))
    end

    local Wall: CFrame = CFrame.new(4, Kit.Floor, 24.55)
    Console(Wall)
    RecordPlayer(Wall * CFrame.new(6.2, 2.87, 0))
    Speaker(CFrame.new(-6.2, Kit.Floor, 24.9) * CFrame.Angles(0, math.rad(-10), 0))
    Speaker(CFrame.new(14.2, Kit.Floor, 24.9) * CFrame.Angles(0, math.rad(10), 0))
    RoundRug(CFrame.new(4, Kit.Floor, 17))
    SnackTable(CFrame.new(4, Kit.Floor + 0.18, 15.6))
    BeanBag(CFrame.new(-5, Kit.Floor, 14) * CFrame.Angles(0, math.rad(200), 0))
    BeanBag(CFrame.new(13, Kit.Floor, 14) * CFrame.Angles(0, math.rad(158), 0), Color3.fromRGB(255, 170, 150))

    Kit.Mesh(Root, "Monstera", "Monstera", 1.15, CFrame.new(-9.2, Kit.Floor, 24.2) * CFrame.Angles(0, 0.6, 0))

    Kit.Finish(Root)
end