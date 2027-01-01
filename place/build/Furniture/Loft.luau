return function(Kit: any): ()
    local Root: Folder = Kit.Area("Loft", false)

    local function At(X: number, Z: number, Yaw: number): CFrame
        return CFrame.new(X, Kit.Loft, Z) * CFrame.Angles(0, math.rad(Yaw), 0)
    end

    local function Bed(CF: CFrame, Tint: Color3?): ()
        local Group: Model = Kit.Group(Root, "Bed")
        Kit.Mesh(Group, "Body", "Bed", 1.12, CF, nil, Tint)
        Kit.Seat(Group, CF * CFrame.new(0, 2.5, -3.4))
        Kit.Solid(Group, Vector3.new(5.4, 2.2, 8), CF * CFrame.new(0, 1.1, 0))
    end

    local function NightTable(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "NightTable")
        Kit.Rounded(Group, "Top", "Oak", Vector3.new(2.2, 0.2, 2), CF * CFrame.new(0, 2.4, 0), 0.07)
        Kit.Block(Group, "Body", "Walnut", Vector3.new(1.9, 1.7, 1.7), CF * CFrame.new(0, 1.46, 0.02))
        Kit.Rounded(Group, "Drawer", "Oak", Vector3.new(1.6, 0.56, 0.1), CF * CFrame.new(0, 1.9, -0.85), 0.04)
        Kit.Ball(Group, "Knob", "Brass", 0.16, CF * CFrame.new(0, 1.9, -0.96))
        Kit.Rounded(Group, "Door", "Oak", Vector3.new(1.6, 0.86, 0.1), CF * CFrame.new(0, 1.12, -0.85), 0.04)
        Kit.Ball(Group, "Knob", "Brass", 0.16, CF * CFrame.new(0.6, 1.2, -0.96))
        for _, X: number in {-0.75, 0.75} do
            Kit.Turned(Group, "Foot", "Oak", {{0.22, 0}, {0.36, 0.62}}, CF * CFrame.new(X, 0, -0.65))
            Kit.Turned(Group, "Foot", "Oak", {{0.22, 0}, {0.36, 0.62}}, CF * CFrame.new(X, 0, 0.65))
        end

        Kit.Turned(
            Group,
            "LampBase",
            "Ceramic",
            {{0.7, 0}, {0.76, 0.06}, {0.4, 0.14}, {0.8, 0.46}, {0.7, 0.74}, {0.3, 1}},
            CF * CFrame.new(0.3, 2.5, 0.3),
            Color3.fromRGB(140, 58, 48)
        )
        Kit.Tube(Group, "LampNeck", "Brass", 0.4, 0.1, CF * CFrame.new(0.3, 3.6, 0.3))
        local Bulb: BasePart = Kit.Ball(Group, "Bulb", "Glow", 0.36, CF * CFrame.new(0.3, 4, 0.3))
        Kit.Shade(Group, 1.7, 1, 1.1, CF * CFrame.new(0.3, 3.6, 0.3))
        Kit.Light(Bulb, 0.8, 16, false)
        Kit.Mesh(Group, "Books", "BookStack", 0.6, CF * CFrame.new(-0.5, 2.5, -0.4) * CFrame.Angles(0, 0.4, 0))
        Kit.Solid(Group, Vector3.new(2, 2.5, 1.9), CF * CFrame.new(0, 1.25, 0))
    end

    local function Trunk(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Trunk")
        Kit.Rounded(
            Group,
            "Body",
            "Cognac",
            Vector3.new(3.8, 1.3, 1.9),
            CF * CFrame.new(0, 0.75, 0),
            0.08,
            Color3.fromRGB(88, 54, 36)
        )
        Kit.Rounded(
            Group,
            "Lid",
            "Cognac",
            Vector3.new(3.84, 0.7, 1.94),
            CF * CFrame.new(0, 1.62, 0),
            0.26,
            Color3.fromRGB(98, 60, 40)
        )
        for _, X: number in {-1.3, 1.3} do
            Kit.Rounded(Group, "Strap", "Walnut", Vector3.new(0.34, 1.94, 2.02), CF * CFrame.new(X, 1.03, 0), 0.05)
            Kit.Rounded(Group, "Buckle", "Brass", Vector3.new(0.4, 0.4, 0.08), CF * CFrame.new(X, 1.26, -1.03), 0.035)
        end

        Kit.Rounded(Group, "Lock", "Brass", Vector3.new(0.5, 0.6, 0.12), CF * CFrame.new(0, 1.3, -0.98), 0.05)
        Kit.Mesh(Group, "Blanket", "FoldedBlanket", 0.95, CF * CFrame.new(-0.4, 1.96, 0))
        Kit.Solid(Group, Vector3.new(3.8, 1.96, 1.9), CF * CFrame.new(0, 0.98, 0))
    end

    local function Pouf(CF: CFrame, Tint: Color3?): ()
        local Group: Model = Kit.Group(Root, "FloorCushion")
        Kit.Mesh(Group, "Body", "Pouf", Vector3.new(3, 1.1, 3), CF, nil, Tint)
        Kit.Seat(Group, CF * CFrame.new(0, 1.05, -0.75))
        Kit.Solid(Group, Vector3.new(2.4, 0.7, 2.4), CF * CFrame.new(0, 0.35, 0))
    end

    local function RoundRug(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Rug")
        local Points: {any} = {}
        for Index = 0, 7 do
            table.insert(Points, {
                Size = Vector3.new(1.3, 0.2, 1.3),
                Frame = CFrame.Angles(0, Index * math.pi / 4, 0)
                    * CFrame.new(0, 0.12, -3.1)
                    * CFrame.Angles(0, math.pi / 4, 0)
            })
        end

        for Index: number, Ring: {any} in {{9.8, "Cream"}, {8.8, "Wine"}, {4.4, "Cream"}, {3.8, "Forest"}} do
            Kit.Tube(Group, "Ring", Ring[2], 0.1 + Index * 0.025, Ring[1], CF * CFrame.new(0, 0.05 + Index * 0.0125, 0))
        end

        Kit.Merge(Group, "Points", "Cream", Points, CF, "LoftRugPoints")
    end

    local function LowTable(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "LowTable")
        Kit.Turned(Group, "Top", "Oak", {{2.7, 1}, {2.9, 1.06}, {2.9, 1.2}, {2.8, 1.25}}, CF)
        Kit.Turned(Group, "Stem", "Walnut", {{1.9, 0}, {1.8, 0.12}, {0.9, 0.3}, {0.8, 0.7}, {1.6, 1}}, CF)
        Kit.Mesh(Group, "Lantern", "Lantern", 0.95, CF * CFrame.new(0.4, 1.25, 0.4))
        Kit.Mesh(Group, "Mug", "Mug", 0.95, CF * CFrame.new(-0.7, 1.25, 0.3))
        Kit.Mesh(Group, "Books", "BookStack", 0.7, CF * CFrame.new(0, 1.25, -0.7) * CFrame.Angles(0, 0.8, 0))
        Kit.Solid(Group, Vector3.new(2.5, 1.25, 2.5), CF * CFrame.new(0, 0.62, 0))
    end

    Bed(At(35.4, 11, 90))
    Bed(At(35.4, 21, 90), Color3.fromRGB(230, 240, 255))
    NightTable(At(38.7, 16, 90))
    Trunk(At(29.8, 21, 90))
    Kit.Mesh(Root, "Teddy", "Teddy", 0.95, At(37.6, 11.8, 80) * CFrame.new(0, 2.7, 0))
    Kit.Slippers(Root, At(31.2, 14.7, 100))
    Kit.Fur(Root, At(34, 16, 90), 1.3)

    Kit.Mesh(Root, "Telescope", "Telescope", 1.15, At(30, -23.4, 8))
    Kit.Solid(Root, Vector3.new(1.6, 5, 1.6), At(30, -23.4, 0) * CFrame.new(0, 2.5, 0))
    Kit.Mesh(Root, "Monstera", "Monstera", 1, At(38, -5.2, 40))

    RoundRug(At(33.4, -14.4, 0))
    LowTable(At(33.4, -14.4, 0) * CFrame.new(0, 0.18, 0))
    Kit.Fur(Root, At(36.4, 2.4, 90), 1.3)
    Pouf(At(36.4, 2.4, 80) * CFrame.new(0, 0.2, 0), Color3.fromRGB(150, 176, 150))
    Pouf(At(30.4, -13.8, -80) * CFrame.new(0, 0.18, 0))
    Pouf(At(34.8, -11.4, 30) * CFrame.new(0, 0.18, 0), Color3.fromRGB(150, 176, 150))
    Pouf(At(34.6, -17.4, 160) * CFrame.new(0, 0.18, 0), Color3.fromRGB(196, 110, 100))
    Kit.Bookcase(Root, 91, At(39.1, -14.4, 90), 7, 2)
    Kit.Mesh(Root, "Fern", "Fern", 1, At(38.4, -20.6, 0))
    Kit.Mesh(Root, "Guitar", "Guitar", 1.1, At(36.2, -25.2, 180) * CFrame.Angles(math.rad(9), 0, 0)):AddTag("Guitar")

    Kit.Finish(Root)
end