return function(Kit: any): ()
    local Root: Folder = Kit.Area("Bar", false)
    local Front: Color3 = Color3.fromRGB(54, 80, 63)
    local Cocoa: Color3, Foam: Color3 = Color3.fromRGB(74, 42, 26), Color3.fromRGB(244, 234, 220)
    local Candy: Color3 = Color3.fromRGB(176, 40, 38)
    local Spice: Color3, Bean: Color3 = Color3.fromRGB(172, 104, 48), Color3.fromRGB(46, 28, 20)

    local function Text(Parent: BasePart, Words: string, Color: Color3, Font: Enum.Font): ()
        local Gui: SurfaceGui = Instance.new("SurfaceGui")
        Gui.Face = Enum.NormalId.Front
        Gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        Gui.PixelsPerStud = 60
        Gui.LightInfluence = 1
        Gui.MaxDistance = 45

        local Label: TextLabel = Instance.new("TextLabel")
        Label.Size = UDim2.fromScale(1, 1)
        Label.BackgroundTransparency = 1
        Label.Font = Font
        Label.Text = Words
        Label.TextColor3 = Color
        Label.TextScaled = true
        Label.Parent = Gui

        Gui.Parent = Parent
    end

    local function Jar(Parent: Instance, CF: CFrame, Scale: number, Fill: Color3): ()
        Kit.Tube(Parent, "JarFill", "Wax", 0.72 * Scale, 0.58 * Scale, CF * CFrame.new(0, 0.4 * Scale, 0), Fill)
        Kit.Tube(Parent, "JarGlass", "Glass", 1.04 * Scale, 0.68 * Scale, CF * CFrame.new(0, 0.52 * Scale, 0))
        Kit.Turned(
            Parent,
            "JarLid",
            "Pine",
            {{0.6, 0}, {0.64, 0.05}, {0.64, 0.16}, {0.5, 0.2}},
            CF * CFrame.new(0, 1.02 * Scale, 0)
        )
    end

    local function EmptyMug(Parent: Instance, CF: CFrame, Tint: Color3): ()
        Kit.Merge(Parent, "Mug", "Ceramic", {
            {
                Size = Vector3.new(0.62, 0.56, 0.56),
                Frame = CFrame.Angles(0, 0, math.pi / 2),
                Kind = Enum.PartType.Cylinder
            },
            {Size = Vector3.new(0.18, 0.08, 0.09), Frame = CFrame.new(0.35, 0.16, 0)},
            {Size = Vector3.new(0.18, 0.08, 0.09), Frame = CFrame.new(0.35, -0.16, 0)},
            {Size = Vector3.new(0.08, 0.4, 0.09), Frame = CFrame.new(0.44, 0, 0)}
        }, CF, "EmptyMug", Tint)
        Kit.Tube(Parent, "MugInside", "Black", 0.02, 0.46, CF * CFrame.new(0, 0.31, 0), Color3.fromRGB(70, 54, 42))
    end

    local function Drawers(Parent: Instance, CF: CFrame): ()
        for Index: number, Y: number in {2.76, 1.9, 0.98} do
            local Height: number = Index == 1 and 0.62 or 0.84
            Kit.Rounded(
                Parent,
                "Drawer",
                "GreenPaint",
                Vector3.new(2.8, Height, 0.12),
                CF * CFrame.new(0, Y, 0),
                0.04,
                Front
            )
            Kit.Rounded(
                Parent,
                "Pull",
                "Brass",
                Vector3.new(0.8, 0.12, 0.16),
                CF * CFrame.new(0, Y + 0.06, -0.12),
                0.05
            )
        end
    end

    local function Doors(Parent: Instance, CF: CFrame): ()
        for _, Side: number in {-1, 1} do
            Kit.Rounded(
                Parent,
                "Door",
                "GreenPaint",
                Vector3.new(1.36, 2.5, 0.12),
                CF * CFrame.new(Side * 0.72, 1.82, 0),
                0.04,
                Front
            )
            Kit.Rounded(
                Parent,
                "DoorPanel",
                "GreenPaint",
                Vector3.new(0.9, 2, 0.1),
                CF * CFrame.new(Side * 0.72, 1.82, -0.04),
                0.045
            )
            Kit.Ball(Parent, "Knob", "Brass", 0.17, CF * CFrame.new(Side * 0.18, 2.5, -0.14))
        end
    end

    local function Range(Parent: Instance, CF: CFrame): ()
        Kit.Rounded(
            Parent,
            "Range",
            "Ceramic",
            Vector3.new(3, 3.4, 3.7),
            CF * CFrame.new(0, 1.9, 1.7),
            0.08,
            Color3.fromRGB(226, 212, 184)
        )
        Kit.Rounded(
            Parent,
            "OvenDoor",
            "Ceramic",
            Vector3.new(2.6, 1.7, 0.14),
            CF * CFrame.new(0, 1.6, -0.2),
            0.05,
            Color3.fromRGB(214, 198, 168)
        )
        Kit.Rounded(
            Parent,
            "OvenGlass",
            "Glow",
            Vector3.new(1.7, 0.8, 0.1),
            CF * CFrame.new(0, 1.5, -0.24),
            0.045,
            Color3.fromRGB(120, 58, 22)
        )
        Kit.Rod(
            Parent,
            "OvenRail",
            "Brass",
            (CF * CFrame.new(-1.1, 2.3, -0.42)).Position,
            (CF * CFrame.new(1.1, 2.3, -0.42)).Position,
            0.1
        )
        Kit.Rounded(Parent, "Towel", "Wine", Vector3.new(0.9, 1.1, 0.12), CF * CFrame.new(0.4, 1.8, -0.48), 0.05)
        Kit.Block(Parent, "TowelStripe", "Cream", Vector3.new(0.88, 0.12, 0.13), CF * CFrame.new(0.4, 1.44, -0.48))
        Kit.Rounded(Parent, "Hob", "Iron", Vector3.new(2.8, 0.12, 3.2), CF * CFrame.new(0, 3.66, 1.7), 0.04)
        for Index = 0, 3 do
            Kit.Turned(
                Parent,
                "Dial",
                "Brass",
                {{0.3, 0}, {0.24, 0.14}},
                CF * CFrame.new(Index * 0.6 - 0.9, 2.9, -0.16) * CFrame.Angles(-math.pi / 2, 0, 0)
            )
            Kit.Turned(
                Parent,
                "Burner",
                "Iron",
                {{1, 0}, {0.96, 0.05}, {0.5, 0.07}},
                CF * CFrame.new(Index % 2 * 1.3 - 0.65, 3.71, 0.9 + Index // 2 * 1.5),
                Color3.fromRGB(56, 52, 50)
            )
        end
    end

    local function Sink(Parent: Instance, CF: CFrame): ()
        Kit.Rounded(Parent, "Sink", "Ceramic", Vector3.new(2.7, 1.1, 2.6), CF * CFrame.new(0, 3.2, 1), 0.1)
        Kit.Block(
            Parent,
            "SinkInside",
            "Ceramic",
            Vector3.new(2.3, 0.02, 2.1),
            CF * CFrame.new(0, 3.755, 1),
            Color3.fromRGB(128, 122, 112)
        )
        Doors(Parent, CF * CFrame.new(0, -0.5, 0))
        Kit.Tube(Parent, "Tap", "Brass", 1.2, 0.16, CF * CFrame.new(0, 4.2, 2.6))
        Kit.Rod(
            Parent,
            "Spout",
            "Brass",
            (CF * CFrame.new(0, 4.76, 2.64)).Position,
            (CF * CFrame.new(0, 4.68, 1.6)).Position,
            0.15
        )
        Kit.Rod(
            Parent,
            "SpoutEnd",
            "Brass",
            (CF * CFrame.new(0, 4.72, 1.64)).Position,
            (CF * CFrame.new(0, 4.44, 1.62)).Position,
            0.15
        )
        for _, X: number in {-0.5, 0.5} do
            Kit.Turned(
                Parent,
                "TapHandle",
                "Brass",
                {{0.2, 0}, {0.12, 0.2}, {0.34, 0.26}, {0.34, 0.34}},
                CF * CFrame.new(X, 3.64, 2.6)
            )
        end
    end

    local function Cabinet(Parent: Instance, CF: CFrame): ()
        Kit.Merge(Parent, "Cabinet", "GreenPaint", {
            {Size = Vector3.new(4.2, 0.16, 1.5), Frame = CFrame.new(0, 0.08, 0)},
            {Size = Vector3.new(4.2, 0.16, 1.5), Frame = CFrame.new(0, 3.92, 0)},
            {Size = Vector3.new(0.16, 4, 1.5), Frame = CFrame.new(-2.02, 2, 0)},
            {Size = Vector3.new(0.16, 4, 1.5), Frame = CFrame.new(2.02, 2, 0)},
            {Size = Vector3.new(4, 0.1, 1.3), Frame = CFrame.new(0, 2, 0.05)},
            {Size = Vector3.new(0.3, 4, 0.14), Frame = CFrame.new(0, 2, -0.75)},
            {Size = Vector3.new(4.2, 0.3, 0.14), Frame = CFrame.new(0, 0.15, -0.75)},
            {Size = Vector3.new(4.2, 0.3, 0.14), Frame = CFrame.new(0, 3.85, -0.75)},
            {Size = Vector3.new(0.3, 4, 0.14), Frame = CFrame.new(-1.95, 2, -0.75)},
            {Size = Vector3.new(0.3, 4, 0.14), Frame = CFrame.new(1.95, 2, -0.75)}
        }, CF, "BarCabinet")
        Kit.Block(Parent, "CabinetBack", "Oak", Vector3.new(4, 3.8, 0.06), CF * CFrame.new(0, 2, 0.7))
        Kit.Block(Parent, "CabinetGlass", "Glass", Vector3.new(3.7, 3.5, 0.04), CF * CFrame.new(0, 2, -0.74)).Transparency =
            0.8
        Kit.Rounded(
            Parent,
            "CabinetCrown",
            "GreenPaint",
            Vector3.new(4.5, 0.24, 1.8),
            CF * CFrame.new(0, 4.1, -0.06),
            0.08
        )
        for _, Side: number in {-1, 1} do
            Kit.Ball(Parent, "Knob", "Brass", 0.17, CF * CFrame.new(Side * 0.24, 1.7, -0.88))
            for Index = 1, 5 do
                Kit.Turned(
                    Parent,
                    "Plate",
                    "Ceramic",
                    {{0.7, 0}, {1.16, 0.07}},
                    CF * CFrame.new(Side * 0.98, 2.02 + Index * 0.07, 0.05),
                    Index % 2 == 0 and Color3.fromRGB(186, 196, 178) or nil
                )
            end

            for Index = -1, 1 do
                EmptyMug(
                    Parent,
                    CF
                        * CFrame.new(Side * 0.98 + Index * 0.56, 0.48, Index % 2 * 0.3 - 0.1)
                        * CFrame.Angles(0, Index * 0.9, 0),
                    Index == 0 and Candy or Foam
                )
            end
        end
    end

    local function Counter(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Counter")
        local Face: CFrame = CF * CFrame.new(0, 0, -1.72)
        Kit.Block(Group, "Kick", "Dark", Vector3.new(23.6, 0.4, 3), CF * CFrame.new(0, 0.2, 0.3))
        Kit.Block(Group, "Carcass", "GreenPaint", Vector3.new(24, 2.96, 3.6), CF * CFrame.new(0, 1.86, 0.14))
        for _, Piece: {number} in {{-7.95, 8.1}, {4.95, 14.1}} do
            Kit.Rounded(
                Group,
                "Worktop",
                "Oak",
                Vector3.new(Piece[2], 0.26, 4),
                CF * CFrame.new(Piece[1], 3.47, -0.02),
                0.07
            )
        end

        Doors(Group, Face * CFrame.new(-10.5, 0, 0))
        Drawers(Group, Face * CFrame.new(-7.5, 0, 0))
        Range(Group, Face * CFrame.new(-3, 0, 0))
        Drawers(Group, Face * CFrame.new(0, 0, 0))
        Sink(Group, Face * CFrame.new(3, 0, 0))
        Drawers(Group, Face * CFrame.new(6, 0, 0))
        Doors(Group, Face * CFrame.new(9, 0, 0))
        Kit.Block(
            Group,
            "Tiles",
            "Ceramic",
            Vector3.new(24, 2.7, 0.1),
            CF * CFrame.new(0, 4.95, 1.62),
            Color3.fromRGB(196, 202, 184)
        ).Material =
            Enum.Material.CeramicTiles
        Kit.Block(Group, "TileEdge", "Oak", Vector3.new(24, 0.16, 0.2), CF * CFrame.new(0, 6.36, 1.6))
        Kit.Solid(Group, Vector3.new(24, 3.6, 4), CF * CFrame.new(0, 1.8, 0))

        local Work: CFrame = CF * CFrame.new(0, 3.6, 0)
        Kit.Mesh(Group, "Kettle", "Kettle", 1, CF * CFrame.new(-3.6, 3.78, 0.7) * CFrame.Angles(0, 0.7, 0))
        Kit.Turned(
            Group,
            "Pot",
            "Iron",
            {{1.1, 0}, {1.24, 0.08}, {1.24, 0.8}, {1.3, 0.84}},
            CF * CFrame.new(-2.36, 3.78, -0.8),
            Color3.fromRGB(150, 44, 38)
        )
        Kit.Tube(Group, "PotCocoa", "Wax", 0.02, 1.12, CF * CFrame.new(-2.36, 4.63, -0.8), Cocoa)
        Kit.Rod(
            Group,
            "Ladle",
            "Brass",
            (CF * CFrame.new(-2.2, 4.6, -0.8)).Position,
            (CF * CFrame.new(-1.5, 5.5, -0.4)).Position,
            0.07
        )

        for Index: number, Fill: Color3 in {Cocoa, Foam, Candy, Spice, Bean} do
            Jar(Group, Work * CFrame.new(-11.2 + Index * 0.86, 0, 1), 0.9 + Index % 2 * 0.2, Fill)
        end

        Kit.Rounded(
            Group,
            "Board",
            "Walnut",
            Vector3.new(2, 0.12, 1.3),
            Work * CFrame.new(-8.2, 0.06, -0.8) * CFrame.Angles(0, 0.2, 0),
            0.05
        )
        Kit.Cookies(Group, Work * CFrame.new(-8.2, 0.12, -0.8))
        Kit.Rounded(Group, "Tray", "Brass", Vector3.new(2.4, 0.08, 1.5), Work * CFrame.new(-0.1, 0.04, -0.4), 0.03)
        for Index = 0, 2 do
            Kit.Mesh(
                Group,
                "CocoaMug",
                "Mug",
                0.9,
                Work * CFrame.new(Index * 0.72 - 0.85, 0.08, Index % 2 * 0.4 - 0.6) * CFrame.Angles(0, Index * 1.3, 0)
            )
        end

        Kit.Turned(
            Group,
            "FruitBowl",
            "Pine",
            {{0.7, 0}, {1.6, 0.44}, {1.66, 0.5}},
            Work * CFrame.new(6.4, 0, -0.2)
        )
        for Index = 0, 4 do
            Kit.Ball(
                Group,
                "Orange",
                "Wax",
                0.52,
                Work
                    * CFrame.new(
                        6.4 + math.cos(Index * 1.57) * (Index < 4 and 0.36 or 0),
                        Index < 4 and 0.62 or 0.92,
                        -0.2 + math.sin(Index * 1.57) * (Index < 4 and 0.36 or 0)
                    ),
                Color3.fromRGB(214, 112, 34)
            )
        end

        Kit.Mesh(Group, "Ivy", "Ivy", 0.8, Work * CFrame.new(4.9, 0, 1))
        for Index = 1, 3 do
            Kit.Rounded(
                Group,
                "Tin",
                "Brass",
                Vector3.new(0.72, 0.9 + Index * 0.14, 0.72),
                Work * CFrame.new(8 + Index * 0.86, 0.45 + Index * 0.07, 0.9),
                0.12,
                ({Candy, Front, Color3.fromRGB(196, 150, 74)})[Index]
            )
            Kit.Rounded(
                Group,
                "TinLid",
                "Brass",
                Vector3.new(0.76, 0.14, 0.76),
                Work * CFrame.new(8 + Index * 0.86, 0.94 + Index * 0.14, 0.9),
                0.05
            )
        end

        Cabinet(Group, CF * CFrame.new(-9.9, 6.5, 0.9))
        Cabinet(Group, CF * CFrame.new(9.9, 6.5, 0.9))

        Kit.Rounded(Group, "Shelf", "Oak", Vector3.new(15.2, 0.2, 1.3), CF * CFrame.new(0, 7.2, 1), 0.06)
        for _, X: number in {-6.6, -2.2, 2.2, 6.6} do
            Kit.Merge(Group, "Bracket", "Iron", {
                {Size = Vector3.new(0.1, 0.8, 0.1), Frame = CFrame.new(0, -0.4, 0.55)},
                {Size = Vector3.new(0.1, 0.1, 1.15), Frame = CFrame.new(0, -0.05, 0)},
                {
                    Size = Vector3.new(0.08, 0.08, 1.1),
                    Frame = CFrame.new(0, -0.38, 0.12) * CFrame.Angles(math.rad(40), 0, 0)
                }
            }, CF * CFrame.new(X, 7.1, 1), "ShelfBracket")
        end

        for Index = 0, 8 do
            local Hook: CFrame = CF * CFrame.new(-6 + Index * 1.5, 7.02, 0.7)
            Kit.Tube(Group, "Hook", "Brass", 0.2, 0.06, Hook)
            EmptyMug(
                Group,
                Hook
                    * CFrame.new(0, -0.5, 0)
                    * CFrame.Angles(0, (Index % 3 - 1) * 0.3, 0)
                    * CFrame.Angles(0, 0, math.pi / 2 + 0.16),
                ({Foam, Candy, Color3.fromRGB(94, 122, 100)})[Index % 3 + 1]
            )
        end

        for Index: number, Fill: Color3 in {Bean, Foam, Spice, Cocoa, Candy, Foam, Cocoa, Spice, Bean, Candy} do
            local X: number = Index <= 5 and -7.6 + Index * 0.86 or 2.4 + (Index - 5) * 0.86
            Jar(Group, CF * CFrame.new(X, 7.3, 1), 0.86 + Index * 7 % 3 * 0.12, Fill)
        end

        local Board: CFrame = CF * CFrame.new(0, 8.86, 1.4)
        Kit.Rounded(Group, "MenuFrame", "Walnut", Vector3.new(5.4, 2.8, 0.2), Board, 0.06)
        Text(
            Kit.Block(
                Group,
                "Menu",
                "Black",
                Vector3.new(5, 2.4, 0.1),
                Board * CFrame.new(0, 0, -0.08),
                Color3.fromRGB(34, 40, 37)
            ),
            "COCOA BAR\nhot cocoa .. free\nmarshmallows .. also free\nsecond cup .. of course",
            Color3.fromRGB(232, 226, 208),
            Enum.Font.PatrickHand
        )
    end

    local function Stool(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Stool")
        for Index = 0, 3 do
            local Turn: CFrame = CF * CFrame.Angles(0, Index * math.pi / 2 + math.pi / 4, 0)
            Kit.Rod(
                Group,
                "Leg",
                "Walnut",
                (Turn * CFrame.new(0, 0, -0.95)).Position,
                (Turn * CFrame.new(0, 2.5, -0.55)).Position,
                0.2
            )
        end

        for Index = 0, 3 do
            local Turn: CFrame = CF * CFrame.new(0, Index % 2 * 0.2 + 0.8, 0) * CFrame.Angles(0, Index * math.pi / 2, 0)
            Kit.Rod(
                Group,
                "Rung",
                "Brass",
                (Turn * CFrame.new(-0.58, 0, -0.58)).Position,
                (Turn * CFrame.new(0.58, 0, -0.58)).Position,
                0.1
            )
        end

        Kit.Turned(
            Group,
            "SeatWood",
            "Walnut",
            {{1.5, 0}, {1.7, 0.06}, {1.7, 0.18}},
            CF * CFrame.new(0, 2.44, 0)
        )
        Kit.Turned(
            Group,
            "SeatPad",
            "Cognac",
            {{1.6, 0}, {1.74, 0.08}, {1.7, 0.22}, {1.4, 0.32}},
            CF * CFrame.new(0, 2.62, 0)
        )
        Kit.Seat(Group, CF * CFrame.new(0, 2.92, 0))
        Kit.Solid(Group, Vector3.new(1.4, 2.6, 1.4), CF * CFrame.new(0, 1.3, 0))
    end

    local function Island(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Island")
        Kit.Rounded(Group, "Top", "Oak", Vector3.new(9.6, 0.34, 3.4), CF * CFrame.new(0, 3.93, 0), 0.1)
        Kit.Block(Group, "Body", "GreenPaint", Vector3.new(8.8, 3.4, 1.8), CF * CFrame.new(0, 2.06, 0.4))
        Kit.Block(Group, "Kick", "Dark", Vector3.new(8.5, 0.4, 1.5), CF * CFrame.new(0, 0.2, 0.4))
        for Index = 0, 3 do
            Kit.Rounded(
                Group,
                "Panel",
                "GreenPaint",
                Vector3.new(1.9, 2.7, 0.12),
                CF * CFrame.new(Index * 2.16 - 3.24, 2.1, -0.52),
                0.05,
                Front
            )
        end

        for Index = 0, 3 do
            local Column: CFrame = CF * CFrame.new(Index * 2.16 - 3.24, 0, 1.34)
            for Row = 0, 1 do
                local Drawer: CFrame = Column * CFrame.new(0, 1.12 + Row * 1.42, 0)
                Kit.Block(Group, "Drawer", "Oak", Vector3.new(1.96, 1.26, 0.12), Drawer)
                Kit.Block(Group, "Pull", "Brass", Vector3.new(0.9, 0.1, 0.12), Drawer * CFrame.new(0, 0.3, 0.12))
            end
        end

        for _, X: number in {-4.3, 4.3} do
            Kit.Turned(
                Group,
                "Leg",
                "Oak",
                {{0.5, 0}, {0.56, 0.3}, {0.4, 0.5}, {0.66, 1.6}, {0.44, 2.6}, {0.62, 2.9}, {0.62, 3.76}},
                CF * CFrame.new(X, 0, -1.2)
            )
        end

        Kit.Solid(Group, Vector3.new(9.4, 4.1, 2.6), CF * CFrame.new(0, 2.05, 0.3))

        local Top: CFrame = CF * CFrame.new(0, 4.1, 0)
        Kit.Cookies(Group, Top * CFrame.new(1.1, 0, 0.3))
        for Index: number, X: number in {-3.4, -1.3, 2.6} do
            Kit.Tube(Group, "Coaster", "Cognac", 0.05, 0.86, Top * CFrame.new(X, 0.025, -0.7))
            Kit.Mesh(Group, "CocoaMug", "Mug", 0.95, Top * CFrame.new(X, 0.05, -0.7) * CFrame.Angles(0, Index * 2.1, 0))
        end

        Jar(Group, Top * CFrame.new(-0.4, 0, 0.7), 1.1, Foam)
        Jar(Group, Top * CFrame.new(-1.3, 0, 0.8), 0.95, Candy)
        Kit.Turned(
            Group,
            "Vase",
            "Ceramic",
            {{0.5, 0}, {0.76, 0.3}, {0.7, 0.6}, {0.36, 0.9}, {0.42, 1}},
            Top * CFrame.new(3.7, 0, 0.6),
            Color3.fromRGB(120, 144, 124)
        )
        for Index = 0, 6 do
            local Base: CFrame = Top
                * CFrame.new(3.7, 0.9, 0.6)
                * CFrame.Angles(0, Index * 0.9, 0)
                * CFrame.Angles(math.rad(14 + Index % 3 * 9), 0, 0)
            Kit.Rod(
                Group,
                "Twig",
                "Dark",
                Base.Position,
                (Base * CFrame.new(0, 1.3 + Index % 2 * 0.4, 0)).Position,
                0.05
            )
            Kit.Ball(Group, "Berry", "Wine", 0.16, Base * CFrame.new(0, 1.34 + Index % 2 * 0.4, 0)).Material =
                Enum.Material.SmoothPlastic
            Kit.Ball(Group, "Berry", "Wine", 0.13, Base * CFrame.new(0.06, 0.94, 0)).Material =
                Enum.Material.SmoothPlastic
        end

        for Index = 0, 3 do
            Stool(CF * CFrame.new(Index * 2.3 - 3.45, 0, -2.5) * CFrame.Angles(0, math.pi, 0))
        end
    end

    local function Pendant(CF: CFrame, Length: number): ()
        local Group: Model = Kit.Group(Root, "Pendant")
        Kit.Tube(Group, "Cord", "Black", Length, 0.06, CF * CFrame.new(0, 0.9 + Length / 2, 0))
        Kit.Turned(Group, "Rose", "Brass", {{0.7, 0}, {0.4, 0.12}}, CF * CFrame.new(0, 0.8 + Length, 0))
        Kit.Turned(
            Group,
            "Dome",
            "GreenPaint",
            {{2, 0}, {1.9, 0.14}, {1.3, 0.56}, {0.5, 0.8}, {0.34, 0.95}},
            CF
        ).Material =
            Enum.Material.Metal
        Kit.Turned(Group, "Rim", "Brass", {{2.06, 0}, {2.04, 0.08}}, CF * CFrame.new(0, -0.03, 0))
        Kit.Tube(Group, "Glow", "Shade", 0.03, 1.84, CF * CFrame.new(0, -0.03, 0), Color3.fromRGB(150, 88, 40))
        local Bulb: BasePart = Kit.Ball(Group, "Bulb", "Glow", 0.44, CF * CFrame.new(0, -0.1, 0))
        Kit.Light(Bulb, 0.75, 15, false)
    end

    local function Chair(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Chair")
        Kit.Rounded(Group, "SeatWood", "Oak", Vector3.new(2, 0.2, 1.9), CF * CFrame.new(0, 1.98, 0), 0.08)
        Kit.Rounded(Group, "Pad", "Wine", Vector3.new(1.8, 0.24, 1.7), CF * CFrame.new(0, 2.16, -0.04), 0.1)
        for _, X: number in {-0.8, 0.8} do
            Kit.Rod(
                Group,
                "Leg",
                "Oak",
                (CF * CFrame.new(X * 1.1, 0, -0.8)).Position,
                (CF * CFrame.new(X * 0.9, 1.94, -0.66)).Position,
                0.2
            )
            Kit.Rod(
                Group,
                "Leg",
                "Oak",
                (CF * CFrame.new(X * 1.1, 0, 0.9)).Position,
                (CF * CFrame.new(X * 0.95, 1.94, 0.72)).Position,
                0.2
            )
            Kit.Rod(
                Group,
                "Post",
                "Oak",
                (CF * CFrame.new(X, 2, 0.8)).Position,
                (CF * CFrame.new(X * 1.06, 4.5, 1.16)).Position,
                0.18
            )
        end

        for Index = -2, 2 do
            Kit.Rod(
                Group,
                "Spindle",
                "Oak",
                (CF * CFrame.new(Index * 0.28, 2, 0.8)).Position,
                (CF * CFrame.new(Index * 0.3, 4.3, 1.13)).Position,
                0.1
            )
        end

        Kit.Rounded(
            Group,
            "Crest",
            "Oak",
            Vector3.new(2, 0.42, 0.18),
            CF * CFrame.new(0, 4.44, 1.16) * CFrame.Angles(math.rad(8), 0, 0),
            0.08
        )
        Kit.Seat(Group, CF * CFrame.new(0, 2.26, -0.05))
        Kit.Solid(Group, Vector3.new(1.9, 2, 1.8), CF * CFrame.new(0, 1, 0))
    end

    local function Nook(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "NookTable")
        Kit.Turned(Group, "Top", "Oak", {{3.5, 2.8}, {3.7, 2.88}, {3.7, 3.02}, {3.6, 3.08}}, CF)
        Kit.Turned(
            Group,
            "Stem",
            "Walnut",
            {{1.7, 0}, {1.6, 0.14}, {0.6, 0.34}, {0.44, 1}, {0.7, 1.6}, {0.4, 2.2}, {1, 2.8}},
            CF
        )
        Kit.Mesh(Group, "Lantern", "Lantern", 0.85, CF * CFrame.new(0.2, 3.08, 0.6))
        Kit.Mesh(Group, "CocoaMug", "Mug", 0.95, CF * CFrame.new(-1, 3.08, 0))
        Kit.Mesh(Group, "CocoaMug", "Mug", 0.95, CF * CFrame.new(1.1, 3.08, -0.3) * CFrame.Angles(0, 2.6, 0))
        for Index = 0, 4 do
            Kit.Block(
                Group,
                "Card",
                "Paper",
                Vector3.new(0.34, 0.015, 0.5),
                CF
                    * CFrame.new(Index * 0.16 - 0.4, 3.09 + Index * 0.012, -0.7)
                    * CFrame.Angles(0, 0.5 - Index * 0.25, 0),
                Index % 2 == 0 and Color3.fromRGB(240, 234, 220) or Color3.fromRGB(150, 44, 40)
            )
        end

        Kit.Solid(Group, Vector3.new(3, 3.08, 3), CF * CFrame.new(0, 1.54, 0))
        Chair(CF * CFrame.new(-2.7, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0))
        Chair(CF * CFrame.new(2.7, 0, 0) * CFrame.Angles(0, math.pi / 2, 0))
    end

    local function Runner(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Runner")
        local Marks: {any} = {}
        for Index = -5, 5 do
            table.insert(Marks, {
                Size = Vector3.new(0.8, 0.14, 0.8),
                Frame = CFrame.new(Index * 1.2, 0.09, 0) * CFrame.Angles(0, math.pi / 4, 0)
            })
        end

        for _, Side: number in {-1, 1} do
            table.insert(Marks, {Size = Vector3.new(14, 0.14, 0.16), Frame = CFrame.new(0, 0.09, Side * 1.15)})
        end

        Kit.Rounded(Group, "Pile", "Forest", Vector3.new(14.6, 0.14, 3), CF * CFrame.new(0, 0.07, 0), 0.06)
        Kit.Merge(Group, "Marks", "Cream", Marks, CF, "RunnerMarks")
    end

    local function Sack(CF: CFrame, Fill: Color3): ()
        local Group: Model = Kit.Group(Root, "Sack")
        Kit.Rounded(
            Group,
            "Body",
            "Cream",
            Vector3.new(1.7, 1.7, 1.5),
            CF * CFrame.new(0, 0.84, 0),
            0.55,
            Color3.fromRGB(170, 140, 98)
        )
        Kit.Turned(
            Group,
            "Roll",
            "Cream",
            {{1.3, 0}, {1.5, 0.12}, {1.34, 0.28}},
            CF * CFrame.new(0, 1.56, 0),
            Color3.fromRGB(150, 122, 84)
        )
        Kit.Turned(Group, "Fill", "Wax", {{1.16, 0}, {0.5, 0.18}}, CF * CFrame.new(0, 1.8, 0), Fill)
    end

    Counter(CFrame.new(38, Kit.Floor, 2) * CFrame.Angles(0, math.pi / 2, 0))
    Island(CFrame.new(30, Kit.Floor, 2) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(0, math.pi, 0))
    Pendant(CFrame.new(30, Kit.Floor + 7.6, -0.4), 2.6)
    Pendant(CFrame.new(30, Kit.Floor + 7.6, 4.4), 2.6)
    Pendant(CFrame.new(31.6, Kit.Floor + 7.6, 20.6), 2.6)
    Runner(CFrame.new(33.8, Kit.Floor, 2) * CFrame.Angles(0, math.pi / 2, 0))
    Nook(CFrame.new(31.6, Kit.Floor, 20.6))
    Sack(CFrame.new(38.6, Kit.Floor, 15.4), Bean)
    Sack(CFrame.new(38.4, Kit.Floor, 17.3) * CFrame.Angles(0, 0.5, 0), Cocoa)

    Kit.Finish(Root)
end