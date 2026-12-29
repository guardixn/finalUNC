return function(Kit: any): ()
    local Root: Folder = Kit.Area("Shelves", false)
    local function Radio(CF: CFrame): ()
        local Radio: Model = Kit.Group(Root, "Radio")
        local Slats: {any}, Marks: {any} = {}, {}
        for Index = -5, 5 do
            table.insert(Slats, {Size = Vector3.new(0.05, 1.12, 0.06), Frame = CFrame.new(Index * 0.14, 0, 0)})
        end

        for Index = -7, 7 do
            table.insert(Marks, {
                Size = Vector3.new(0.025, Index % 2 == 0 and 0.16 or 0.09, 0.02),
                Frame = CFrame.new(Index * 0.085, 0, 0)
            })
        end

        Kit.Rounded(
            Radio,
            "Body",
            "Walnut",
            Vector3.new(3.8, 2.2, 1.4),
            CF * CFrame.new(0, 1.22, 0),
            0.34,
            Color3.fromRGB(122, 70, 40)
        ):AddTag(Kit.Single)
        Kit.Rounded(
            Radio,
            "Face",
            "Cream",
            Vector3.new(3.4, 1.8, 0.2),
            CF * CFrame.new(0, 1.22, -0.64),
            0.09,
            Color3.fromRGB(214, 196, 158)
        ).Material =
            Enum.Material.SmoothPlastic
        Kit.Rounded(Radio, "Trim", "Brass", Vector3.new(3.5, 1.9, 0.12), CF * CFrame.new(0, 1.22, -0.63), 0.05)
        Kit.Rounded(
            Radio,
            "Grille",
            "Cognac",
            Vector3.new(1.62, 1.3, 0.12),
            CF * CFrame.new(0.76, 1.32, -0.71),
            0.05,
            Color3.fromRGB(140, 104, 60)
        ).Material =
            Enum.Material.Fabric
        Kit.Merge(Radio, "Slats", "Brass", Slats, CF * CFrame.new(0.76, 1.32, -0.78), "RadioSlats")
        Kit.Rounded(
            Radio,
            "DialFrame",
            "Brass",
            Vector3.new(1.44, 0.74, 0.1),
            CF * CFrame.new(-0.84, 1.6, -0.71),
            0.045
        )
        Kit.Block(
            Radio,
            "Display",
            "Glow",
            Vector3.new(1.3, 0.6, 0.06),
            CF * CFrame.new(-0.84, 1.6, -0.74),
            Color3.fromRGB(168, 104, 48)
        )
        Kit.Merge(Radio, "Dial", "Dark", Marks, CF * CFrame.new(-0.84, 1.45, -0.77), "RadioMarks")
        Kit.Block(
            Radio,
            "Needle",
            "Wine",
            Vector3.new(0.04, 0.5, 0.02),
            CF * CFrame.new(-0.6, 1.6, -0.785),
            Color3.fromRGB(190, 36, 30)
        ).Material =
            Enum.Material.SmoothPlastic

        for Index: number, Name: string in {"VolumeKnob", "TuneKnob"} do
            local Knob: CFrame = CF * CFrame.new(-1.88 + Index * 0.7, 0.8, -0.72) * CFrame.Angles(math.pi / 2, 0, 0)
            Kit.Merge(Radio, Name, "Dark", {
                {
                    Size = Vector3.new(0.3, 0.44, 0.44),
                    Frame = CFrame.new(0, -0.13, 0) * CFrame.Angles(0, 0, math.pi / 2),
                    Kind = Enum.PartType.Cylinder
                },
                {
                    Size = Vector3.new(0.36, 0.05, 0.05),
                    Frame = CFrame.new(0, -0.27, -0.12) * CFrame.Angles(0, math.pi / 2, 0)
                }
            }, Knob, "RadioKnob"):AddTag(Kit.Single)
            Kit.Tube(Radio, "KnobRing", "Brass", 0.05, 0.54, Knob * CFrame.new(0, -0.02, 0))
        end

        for Index = 0, 3 do
            Kit.Rounded(
                Radio,
                "Button",
                "Ceramic",
                Vector3.new(0.2, 0.12, 0.12),
                CF * CFrame.new(0.28 + Index * 0.32, 0.5, -0.76),
                0.03
            )
        end

        for _, X: number in {-1.4, 1.4} do
            Kit.Turned(Radio, "Foot", "Brass", {{0.2, 0}, {0.28, 0.14}}, CF * CFrame.new(X, 0, -0.35))
            Kit.Turned(Radio, "Foot", "Brass", {{0.2, 0}, {0.28, 0.14}}, CF * CFrame.new(X, 0, 0.35))
            Kit.Rod(
                Radio,
                "HandlePost",
                "Brass",
                (CF * CFrame.new(X * 0.8, 2.26, 0)).Position,
                (CF * CFrame.new(X * 0.8, 2.62, 0)).Position,
                0.1
            )
        end

        Kit.Rounded(Radio, "Handle", "Cognac", Vector3.new(2.5, 0.16, 0.3), CF * CFrame.new(0, 2.64, 0), 0.07)
        local Mast: Vector3, Tip: Vector3 =
            (CF * CFrame.new(1.55, 2.2, 0.45)).Position, (CF * CFrame.new(2.5, 4.9, 0.6)).Position
        Kit.Rod(Radio, "Antenna", "Brass", Mast, Tip, 0.05)
        Kit.Rod(Radio, "AntennaBase", "Brass", Mast, Mast:Lerp(Tip, 0.45), 0.09)
        Kit.Ball(Radio, "AntennaTip", "Brass", 0.13, CFrame.new(Tip))
    end

    local function Sideboard(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Sideboard")
        Kit.Rounded(Group, "Top", "Oak", Vector3.new(7.4, 0.24, 2.4), CF * CFrame.new(0, 3.88, 0), 0.08)
        Kit.Rounded(Group, "Body", "GreenPaint", Vector3.new(7, 3.3, 2.1), CF * CFrame.new(0, 2.12, 0.05), 0.06)
        Kit.Rounded(Group, "Plinth", "GreenPaint", Vector3.new(7.2, 0.26, 2.24), CF * CFrame.new(0, 0.56, 0), 0.08)
        for _, X: number in {-3.2, 3.2} do
            for _, Z: number in {-0.85, 0.85} do
                Kit.Turned(
                    Group,
                    "Foot",
                    "Oak",
                    {{0.3, 0}, {0.46, 0.2}, {0.36, 0.45}},
                    CF * CFrame.new(X, 0, Z)
                )
            end
        end

        for Index = -1, 1 do
            local Drawer: CFrame = CF * CFrame.new(Index * 2.28, 3.3, -1.02)
            Kit.Rounded(
                Group,
                "Drawer",
                "GreenPaint",
                Vector3.new(2.14, 0.62, 0.12),
                Drawer,
                0.04,
                Color3.fromRGB(54, 80, 63)
            )
            Kit.Rounded(Group, "Pull", "Brass", Vector3.new(0.6, 0.12, 0.16), Drawer * CFrame.new(0, 0, -0.12), 0.05)

            local Door: CFrame = CF * CFrame.new(Index * 2.28, 1.82, -1.02)
            Kit.Rounded(
                Group,
                "Door",
                "GreenPaint",
                Vector3.new(2.14, 2.1, 0.12),
                Door,
                0.04,
                Color3.fromRGB(54, 80, 63)
            )
            Kit.Rounded(
                Group,
                "DoorPanel",
                "GreenPaint",
                Vector3.new(1.5, 1.46, 0.1),
                Door * CFrame.new(0, 0, -0.04),
                0.045
            )
            Kit.Ball(Group, "Knob", "Brass", 0.17, Door * CFrame.new(Index == 1 and -0.9 or 0.9, 0.3, -0.13))
        end

        Kit.Solid(Group, Vector3.new(7.2, 4, 2.3), CF * CFrame.new(0, 2, 0))
    end

    local function WoodBasket(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "WoodBasket")
        local Straw: Color3, Weave: Color3 = Color3.fromRGB(158, 112, 66), Color3.fromRGB(124, 84, 48)

        Kit.Turned(Group, "Basket", "Cream", {{2.3, 0}, {2.9, 0.9}, {3, 1.7}}, CF, Straw)
        for Index: number, Wide: number in {2.62, 2.94, 3.06} do
            Kit.Turned(
                Group,
                "Band",
                "Cream",
                {{Wide, 0}, {Wide + 0.06, 0.09}, {Wide, 0.18}},
                CF * CFrame.new(0, Index * 0.62 - 0.26, 0),
                Weave
            )
        end

        for _, Side: number in {-1, 1} do
            local Grip: CFrame = CF * CFrame.new(0, 1.7, Side * 1.5)
            for _, X: number in {-0.4, 0.4} do
                Kit.Tube(Group, "Grip", "Cream", 0.6, 0.16, Grip * CFrame.new(X, 0.2, 0), Weave)
            end

            Kit.Tube(
                Group,
                "Grip",
                "Cream",
                0.96,
                0.18,
                Grip * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2),
                Weave
            )
        end

        for Index = 0, 6 do
            local Angle: number, Reach: number = Index * 1.05, Index < 6 and 0.8 or 0
            local Log: CFrame = CF
                * CFrame.new(math.cos(Angle) * Reach, 1.5 + Index * 5 % 3 * 0.14, math.sin(Angle) * Reach)
                * CFrame.Angles(math.sin(Angle) * 0.2, Index, -math.cos(Angle) * 0.2)
            local Wide: number = 0.56 + Index % 3 * 0.08
            Kit.Tube(Group, "Log", "Dark", 2, Wide, Log, Color3.fromRGB(86, 60, 42))
            Kit.Tube(Group, "LogEnd", "Pine", 2.04, Wide - 0.12, Log, Color3.fromRGB(206, 164, 112))
            Kit.Tube(Group, "LogHeart", "Oak", 2.05, Wide * 0.3, Log)
        end
    end

    local Corner: CFrame = CFrame.new(-34, Kit.Floor, 20) * CFrame.Angles(0, math.rad(-45), 0)
    Sideboard(Corner)
    Radio(Corner * CFrame.new(0, 4, 0))
    Kit.Mesh(Root, "Ivy", "Ivy", 0.85, Corner * CFrame.new(-2.8, 4, 0.1))
    Kit.Mesh(Root, "Books", "BookStack", 0.8, Corner * CFrame.new(2.8, 4, 0.2) * CFrame.Angles(0, 0.4, 0))
    Kit.Turned(
        Root,
        "Candle",
        "Wax",
        {{0.4, 0}, {0.4, 0.5}, {0.3, 0.54}},
        Corner * CFrame.new(2.8, 4 + 0.88, 0.2)
    )
    Kit.Turned(
        Root,
        "Flame",
        "Glow",
        {{0.03, 0}, {0.11, 0.08}, {0.09, 0.15}, {0.02, 0.3}},
        Corner * CFrame.new(2.8, 4 + 1.44, 0.2)
    )

    Kit.Bookcase(Root, 71, CFrame.new(-22.7, Kit.Floor, 25.1), 6.6, 5)
    Kit.Bookcase(Root, 77, CFrame.new(-15.6, Kit.Floor, 25.1), 6.6, 5)
    Kit.Bookcase(Root, 83, CFrame.new(-39.1, Kit.Floor, -13.8) * CFrame.Angles(0, -math.pi / 2, 0), 6.6, 5)

    Kit.Mesh(
        Root,
        "Guitar",
        "Guitar",
        1.1,
        CFrame.new(-39, Kit.Floor, 14.6)
            * CFrame.Angles(0, -math.pi / 2, 0)
            * CFrame.Angles(math.rad(-8), 0, math.rad(4))
    )
    WoodBasket(CFrame.new(-36.6, Kit.Floor, 11.4) * CFrame.Angles(0, 0.4, 0))
    Kit.Solid(Root, Vector3.new(3, 2.6, 3), CFrame.new(-36.6, Kit.Floor + 1.3, 11.4))
    Kit.Mesh(
        Root,
        "FireTools",
        "FireTools",
        1.05,
        CFrame.new(-34.4, Kit.Floor, -10) * CFrame.Angles(0, -math.pi / 2, 0)
    )

    Kit.Finish(Root)
end