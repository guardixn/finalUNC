return function(Kit: any): ()
    local Root: Folder = Kit.Area("Desk", false)
    local Shuffle: Random = Random.new(9)
    local Beige: Color3, Shell: Color3 = Color3.fromRGB(204, 190, 158), Color3.fromRGB(186, 171, 138)
    local Origin: CFrame = CFrame.new(33, Kit.Floor, -20) * CFrame.Angles(0, math.rad(104), 0)

    local function Table(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Table")
        Kit.Rounded(Group, "Top", "Oak", Vector3.new(10.6, 0.3, 4.6), CF * CFrame.new(0, 3, 0), 0.09)
        Kit.Rounded(
            Group,
            "Leather",
            "Cognac",
            Vector3.new(6, 0.06, 2.2),
            CF * CFrame.new(-0.6, 3.14, -1),
            0.025,
            Color3.fromRGB(56, 74, 58)
        )
        Kit.Block(Group, "Modesty", "Walnut", Vector3.new(5.4, 1.9, 0.14), CF * CFrame.new(0, 1.9, 1.7))
        for _, Side: number in {-1, 1} do
            local Pedestal: CFrame = CF * CFrame.new(Side * 3.85, 0, 0.1)
            Kit.Block(
                Group,
                "Pedestal",
                "Oak",
                Vector3.new(2.5, 2.6, 4),
                Pedestal * CFrame.new(0, 1.56, 0),
                Color3.fromRGB(128, 86, 52)
            )
            Kit.Rounded(
                Group,
                "Plinth",
                "Walnut",
                Vector3.new(2.66, 0.3, 4.16),
                Pedestal * CFrame.new(0, 0.15, 0),
                0.06
            )
            for Index = 0, 2 do
                Kit.Rounded(
                    Group,
                    "Drawer",
                    "Oak",
                    Vector3.new(2.2, 0.74, 0.12),
                    Pedestal * CFrame.new(0, 0.72 + Index * 0.83, -2.02),
                    0.04
                )
                Kit.Rounded(
                    Group,
                    "Pull",
                    "Brass",
                    Vector3.new(0.7, 0.13, 0.16),
                    Pedestal * CFrame.new(0, 0.76 + Index * 0.83, -2.13),
                    0.05
                )
            end
        end

        Kit.Solid(Group, Vector3.new(10.6, 3.15, 4.4), CF * CFrame.new(0, 1.58, 0.1))
        for _, Side: number in {-1, 1} do
            Kit.Rounded(
                Group,
                "Post",
                "Walnut",
                Vector3.new(0.34, 9.6, 0.34),
                CF * CFrame.new(Side * 5.1, 4.8, 2.4),
                0.07
            )
        end
    end

    local function Monitor(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Monitor")
        local Vents: {any}, Slots: {any} = {}, {}
        for Index = -8, 8 do
            table.insert(Vents, {Size = Vector3.new(0.12, 0.04, 0.8), Frame = CFrame.new(Index * 0.24, 0, 0)})
        end

        for Index = 0, 4 do
            table.insert(Slots, {Size = Vector3.new(1.5, 0.05, 0.05), Frame = CFrame.new(0, Index * 0.1, 0)})
        end

        Kit.Rounded(Group, "Case", "Plastic", Vector3.new(6.6, 0.95, 3), CF * CFrame.new(0, 0.5, -0.05), 0.08, Beige)
        Kit.Rounded(
            Group,
            "CaseFace",
            "Plastic",
            Vector3.new(6.4, 0.78, 0.1),
            CF * CFrame.new(0, 0.5, -1.56),
            0.04,
            Shell
        )
        for Index = 0, 1 do
            Kit.Rounded(
                Group,
                "Drive",
                "Plastic",
                Vector3.new(1.7, 0.26, 0.08),
                CF * CFrame.new(1.9, 0.34 + Index * 0.34, -1.6),
                0.03,
                Color3.fromRGB(150, 138, 112)
            )
            Kit.Block(
                Group,
                "DriveSlot",
                "Black",
                Vector3.new(1.3, 0.05, 0.02),
                CF * CFrame.new(1.9, 0.36 + Index * 0.34, -1.645)
            )
            Kit.Block(
                Group,
                "DriveLight",
                "Glow",
                Vector3.new(0.08, 0.05, 0.02),
                CF * CFrame.new(1.16, 0.27 + Index * 0.34, -1.645),
                Index == 0 and Color3.fromRGB(180, 70, 20) or Color3.fromRGB(70, 60, 48)
            )
        end

        Kit.Merge(Group, "Slots", "Black", Slots, CF * CFrame.new(-1.9, 0.3, -1.61), "CaseSlots")
        Kit.Rounded(
            Group,
            "PowerButton",
            "Plastic",
            Vector3.new(0.3, 0.3, 0.12),
            CF * CFrame.new(0.4, 0.5, -1.62),
            0.05,
            Color3.fromRGB(150, 56, 44)
        )
        Kit.Block(
            Group,
            "PowerLight",
            "Glow",
            Vector3.new(0.1, 0.1, 0.02),
            CF * CFrame.new(0, 0.5, -1.62),
            Color3.fromRGB(70, 170, 70)
        )
        Kit.Turned(
            Group,
            "Swivel",
            "Plastic",
            {{3.4, 0}, {3, 0.12}, {2.2, 0.3}},
            CF * CFrame.new(0, 0.98, 0.2),
            Shell
        )

        local Head: CFrame = CF * CFrame.new(0, 3.56, 0)
        Kit.Rounded(Group, "Shell", "Plastic", Vector3.new(6.4, 4.9, 1.7), Head * CFrame.new(0, 0, -0.35), 0.24, Beige)
        Kit.Rounded(
            Group,
            "ShellMiddle",
            "Plastic",
            Vector3.new(5.7, 4.3, 1.1),
            Head * CFrame.new(0, 0.05, 0.5),
            0.3,
            Beige
        )
        Kit.Rounded(
            Group,
            "ShellBack",
            "Plastic",
            Vector3.new(4.2, 3.2, 0.8),
            Head * CFrame.new(0, 0.1, 1.02),
            0.3,
            Shell
        )
        Kit.Merge(Group, "Vents", "Black", Vents, Head * CFrame.new(0, 2.2, 0.4), "MonitorVents")
        Kit.Rounded(
            Group,
            "Bezel",
            "Plastic",
            Vector3.new(5.7, 4.1, 0.14),
            Head * CFrame.new(0, 0.22, -1.2),
            0.06,
            Color3.fromRGB(92, 84, 70)
        )
        Kit.Rounded(Group, "ScreenEdge", "Black", Vector3.new(5.2, 3.8, 0.14), Head * CFrame.new(0, 0.22, -1.24), 0.06)
        Kit.Block(
            Group,
            "Screen",
            "Black",
            Vector3.new(5, 3.6, 0.1),
            Head * CFrame.new(0, 0.22, -1.28),
            Color3.fromRGB(12, 22, 18)
        )
        Kit.Rounded(Group, "Badge", "Brass", Vector3.new(0.9, 0.16, 0.06), Head * CFrame.new(-2.1, -2.1, -1.2), 0.025)
        for Index = 0, 2 do
            Kit.Turned(
                Group,
                "Knob",
                "Black",
                {{0.26, 0}, {0.2, 0.12}},
                Head * CFrame.new(1.5 + Index * 0.42, -2.1, -1.19) * CFrame.Angles(-math.pi / 2, 0, 0),
                Color3.fromRGB(70, 64, 54)
            )
        end

        for Index: number, Note: Vector3 in {Vector3.new(2.95, 1.2, 0.1), Vector3.new(-2.95, 1.6, -0.08)} do
            Kit.Block(
                Group,
                "StickyNote",
                "Paper",
                Vector3.new(0.6, 0.6, 0.02),
                Head * CFrame.new(Note.X, Note.Y, -1.29) * CFrame.Angles(0, 0, Note.Z),
                Index == 1 and Color3.fromRGB(240, 208, 92) or Color3.fromRGB(236, 150, 132)
            )
        end
    end

    local function Keyboard(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Keyboard")
        local Light: {any}, Dark: {any} = {}, {}
        for Line = 0, 4 do
            for Index = 0, 13 do
                if Line == 0 and Index > 2 and Index < 10 then
                    continue
                end

                local Side: boolean = Index == 0 or Index > 11 or Line == 4 and Index ~= 7
                table.insert(Side and Dark or Light, {
                    Size = Vector3.new(0.2, 0.12, 0.19),
                    Frame = CFrame.new((Index - 6.5) * 0.225, 0.2 + Line * 0.035, (Line - 2) * 0.22)
                })
            end
        end

        table.insert(Light, {Size = Vector3.new(1.5, 0.12, 0.19), Frame = CFrame.new(-0.1, 0.2, -0.44)})
        Kit.Rounded(
            Group,
            "Case",
            "Plastic",
            Vector3.new(3.5, 0.22, 1.4),
            CF * CFrame.new(0, 0.12, 0) * CFrame.Angles(math.rad(-5), 0, 0),
            0.07,
            Beige
        )
        Kit.Merge(Group, "Keys", "Plastic", Light, CF, "KeysLight", Color3.fromRGB(226, 216, 190))
        Kit.Merge(Group, "SideKeys", "Plastic", Dark, CF, "KeysDark", Color3.fromRGB(150, 134, 106))
    end

    local function Lamp(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "DeskLamp")
        local Elbow: CFrame, Neck: CFrame = CF * CFrame.new(0.9, 2.1, 0.3), CF * CFrame.new(-0.3, 3.5, -0.3)
        Kit.Turned(Group, "Base", "GreenPaint", {{1.5, 0}, {1.5, 0.1}, {1.2, 0.2}, {0.4, 0.3}}, CF).Material =
            Enum.Material.Metal
        Kit.Rod(Group, "Arm", "Brass", (CF * CFrame.new(0, 0.2, 0)).Position, Elbow.Position, 0.12)
        Kit.Ball(Group, "Joint", "Brass", 0.26, Elbow)
        Kit.Rod(Group, "Arm", "Brass", Elbow.Position, Neck.Position, 0.12)
        Kit.Ball(Group, "Joint", "Brass", 0.26, Neck)

        local Head: CFrame = Neck * CFrame.new(-0.3, -0.5, -0.1) * CFrame.Angles(0, 0, math.rad(-22))
        Kit.Turned(
            Group,
            "Hood",
            "GreenPaint",
            {{1.6, 0}, {1.4, 0.3}, {0.6, 0.62}, {0.4, 0.8}},
            Head * CFrame.new(0, -0.2, 0)
        ).Material =
            Enum.Material.Metal
        Kit.Tube(Group, "Glow", "Shade", 0.03, 1.46, Head * CFrame.new(0, -0.2, 0), Color3.fromRGB(150, 88, 40))
        local Bulb: BasePart = Kit.Ball(Group, "Bulb", "Glow", 0.44, Head * CFrame.new(0, -0.22, 0))
        Kit.Light(Bulb, 1.1, 14, false)
    end

    local function Board(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "CorkBoard")
        local Papers: {Color3} = {
            Color3.fromRGB(238, 230, 208),
            Color3.fromRGB(240, 208, 92),
            Color3.fromRGB(196, 214, 196),
            Color3.fromRGB(236, 176, 150),
            Color3.fromRGB(214, 222, 230)
        }
        local Pins: {Vector3} = {}

        Kit.Rounded(Group, "Frame", "Walnut", Vector3.new(10.4, 4.9, 0.2), CF, 0.07)
        Kit.Block(
            Group,
            "Cork",
            "Clay",
            Vector3.new(9.9, 4.4, 0.1),
            CF * CFrame.new(0, 0, -0.08),
            Color3.fromRGB(176, 126, 80)
        ).Material =
            Enum.Material.Cardboard

        for Index = 0, 17 do
            local X: number = (Index % 6 - 2.5) * 1.62 + Shuffle:NextNumber(-0.22, 0.22)
            local Y: number = 1.45 - Index // 6 * 1.45 + Shuffle:NextNumber(-0.16, 0.16)
            local Paper: CFrame = CF
                * CFrame.new(X, Y, -0.14 - Index % 3 * 0.008)
                * CFrame.Angles(0, 0, Shuffle:NextNumber(-0.14, 0.14))
            local Photo: boolean = Index % 4 == 1
            local Size: Vector3 = Photo and Vector3.new(0.95, 1.1, 0.02)
                or Vector3.new(Shuffle:NextNumber(0.8, 1.2), Shuffle:NextNumber(0.8, 1.3), 0.02)

            Kit.Block(
                Group,
                "Note",
                "Paper",
                Size,
                Paper,
                Photo and Color3.fromRGB(240, 238, 230) or Papers[Shuffle:NextInteger(1, #Papers)]
            )
            if Photo then
                Kit.Block(
                    Group,
                    "Photo",
                    "Paper",
                    Vector3.new(0.78, 0.74, 0.02),
                    Paper * CFrame.new(0, 0.1, -0.01),
                    Color3.fromHSV(Shuffle:NextNumber(0.52, 0.66), 0.4, Shuffle:NextNumber(0.4, 0.8))
                )
                Kit.Block(
                    Group,
                    "PhotoSnow",
                    "Paper",
                    Vector3.new(0.78, 0.26, 0.02),
                    Paper * CFrame.new(0, -0.14, -0.014),
                    Color3.fromRGB(226, 232, 240)
                )
            else
                for Line = 1, 3 do
                    Kit.Block(
                        Group,
                        "Line",
                        "Iron",
                        Vector3.new(Size.X * Shuffle:NextNumber(0.45, 0.8), 0.04, 0.01),
                        Paper * CFrame.new(0, Size.Y * 0.24 - Line * 0.17, -0.014),
                        Color3.fromRGB(84, 80, 76)
                    ).Material =
                        Enum.Material.SmoothPlastic
                end
            end

            local Pin: CFrame = Paper * CFrame.new(0, Size.Y / 2 - 0.1, -0.05)
            Kit.Ball(
                Group,
                "Pin",
                "Wine",
                0.13,
                Pin,
                Index % 2 == 0 and Color3.fromRGB(196, 44, 38) or Color3.fromRGB(56, 110, 78)
            ).Material =
                Enum.Material.SmoothPlastic
            table.insert(Pins, Pin.Position)
        end

        for _, Pair: {number} in {{1, 8}, {8, 4}, {4, 11}, {11, 6}} do
            Kit.Rod(Group, "String", "Wine", Pins[Pair[1]], Pins[Pair[2]], 0.035, Color3.fromRGB(176, 40, 36))
        end

        local Sign: Part =
            Kit.Rounded(Group, "Sign", "Oak", Vector3.new(3.8, 0.7, 0.22), CF * CFrame.new(0, 2.86, -0.06), 0.08)
        local Gui: SurfaceGui = Instance.new("SurfaceGui")
        Gui.Face = Enum.NormalId.Front
        Gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        Gui.PixelsPerStud = 60
        Gui.LightInfluence = 1
        Gui.MaxDistance = 40

        local Label: TextLabel = Instance.new("TextLabel")
        Label.Size = UDim2.fromScale(1, 1)
        Label.BackgroundTransparency = 1
        Label.Font = Enum.Font.Merriweather
        Label.Text = "TEST BENCH"
        Label.TextColor3 = Color3.fromRGB(52, 32, 20)
        Label.TextScaled = true
        Label.Parent = Gui

        Gui.Parent = Sign
    end

    local function Clutter(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Clutter")
        Kit.Mesh(Group, "Mug", "Mug", 0.95, CF * CFrame.new(-3.5, 0, -1.4) * CFrame.Angles(0, 1, 0))
        for Index = 1, 5 do
            Kit.Block(
                Group,
                "Sheet",
                "Paper",
                Vector3.new(1.2, 0.03, 1.6),
                CF * CFrame.new(3.6, Index * 0.03, -1.1) * CFrame.Angles(0, Shuffle:NextNumber(-0.14, 0.14) - 0.1, 0)
            )
        end

        Kit.Turned(
            Group,
            "Cup",
            "Ceramic",
            {{0.5, 0}, {0.56, 0.7}},
            CF * CFrame.new(4.6, 0, 0.7),
            Color3.fromRGB(130, 56, 46)
        )
        for Index = 0, 4 do
            local Base: CFrame = CF * CFrame.new(4.6, 0.1, 0.7) * CFrame.Angles(0, Index * 1.26, 0)
            local Pencil: CFrame = Base * CFrame.Angles(math.rad(12), 0, 0)
            Kit.Tube(
                Group,
                "Pencil",
                "Pine",
                1.2,
                0.08,
                Pencil * CFrame.new(0, 0.6, 0),
                Color3.fromHSV(Index * 0.21 % 1, 0.55, 0.7)
            )
        end

        for Index = 0, 2 do
            local Disk: CFrame = CF
                * CFrame.new(-3.5 + Index * 0.12, 0.03 + Index * 0.05, 0)
                * CFrame.Angles(0, Index * 0.4 - 0.2, 0)
            Kit.Block(
                Group,
                "Disk",
                "Plastic",
                Vector3.new(0.8, 0.05, 0.8),
                Disk,
                ({Color3.fromRGB(44, 56, 84), Color3.fromRGB(124, 44, 40), Color3.fromRGB(46, 74, 56)})[Index + 1]
            )
            Kit.Block(Group, "DiskLabel", "Paper", Vector3.new(0.56, 0.052, 0.34), Disk * CFrame.new(0, 0.002, -0.16))
        end

        Kit.Mesh(Group, "Books", "BookStack", 0.85, CF * CFrame.new(4.2, 0, 1.6) * CFrame.Angles(0, 0.5, 0))
        Kit.Rounded(
            Group,
            "Mouse",
            "Plastic",
            Vector3.new(0.4, 0.2, 0.62),
            CF * CFrame.new(1.9, 0.12, -1.3),
            0.08,
            Beige
        )
        Kit.Block(
            Group,
            "MouseButton",
            "Plastic",
            Vector3.new(0.3, 0.02, 0.2),
            CF * CFrame.new(1.9, 0.225, -1.46),
            Color3.fromRGB(150, 134, 106)
        )
    end

    local Top: CFrame = Origin * CFrame.new(0, 3.15, 0)
    Table(Origin)
    Monitor(Top * CFrame.new(-0.6, 0, 0.75))
    Keyboard(Top * CFrame.new(-0.6, 0.03, -1.45))
    Lamp(Top * CFrame.new(-4.2, 0, 1))
    Board(Origin * CFrame.new(0, 6.85, 2.34))
    Clutter(Top)

    local Chair: CFrame = Origin * CFrame.new(-0.6, 0, -4) * CFrame.Angles(0, math.rad(172), 0)
    local Group: Model = Kit.Group(Root, "DeskChair")
    Kit.Mesh(Group, "Body", "DeskChair", 1, Chair)
    Kit.Seat(Group, Chair * CFrame.new(0, 2.2, -0.1))
    Kit.Solid(Group, Vector3.new(2, 1.9, 2), Chair * CFrame.new(0, 0.95, 0))

    Kit.Rounded(Root, "Mat", "Wine", Vector3.new(8.4, 0.12, 5.4), Origin * CFrame.new(-0.4, 0.06, -4), 0.05)
    Kit.Merge(Root, "MatLines", "Cream", {
        {Size = Vector3.new(7.8, 0.1, 0.16), Frame = CFrame.new(0, 0, -2.3)},
        {Size = Vector3.new(7.8, 0.1, 0.16), Frame = CFrame.new(0, 0, 2.3)},
        {Size = Vector3.new(0.16, 0.1, 4.4), Frame = CFrame.new(-3.8, 0, 0)},
        {Size = Vector3.new(0.16, 0.1, 4.4), Frame = CFrame.new(3.8, 0, 0)}
    }, Origin * CFrame.new(-0.4, 0.09, -4), "DeskMat")

    Kit.Mesh(Root, "Fern", "Fern", 1.1, CFrame.new(38.2, Kit.Floor, -24.2))

    Kit.Finish(Root)
end