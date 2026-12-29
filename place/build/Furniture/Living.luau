return function(Kit: any): ()
    local Root: Folder = Kit.Area("Living")
    local Shuffle: Random = Random.new(12)
    local Wine: Color3, Green: Color3 = Color3.fromRGB(120, 38, 38), Color3.fromRGB(50, 78, 58)
    local Cream: Color3 = Color3.fromRGB(228, 214, 188)

    local function At(X: number, Z: number, Yaw: number): CFrame
        return CFrame.new(X, Kit.Floor, Z) * CFrame.Angles(0, math.rad(Yaw), 0)
    end

    local function Sofa(Name: string, LookName: string, Seam: Color3, CF: CFrame, Taken: number?): Model
        local Group: Model = Kit.Group(Root, Name)
        local Width: number, Depth: number = 14.4, 5.8

        for _, X: number in {-6.5, 0, 6.5} do
            for _, Z: number in {-2.4, 2.4} do
                Kit.Turned(
                    Group,
                    "Foot",
                    "Dark",
                    {{0.4, 0}, {0.44, 0.08}, {0.66, 0.42}},
                    CF * CFrame.new(X, 0, Z)
                )
            end
        end

        Kit.Rounded(
            Group,
            "Rail",
            "Walnut",
            Vector3.new(Width - 0.3, 0.36, Depth - 0.4),
            CF * CFrame.new(0, 0.56, 0),
            0.1
        )
        Kit.Rounded(
            Group,
            "Base",
            LookName,
            Vector3.new(Width - 0.2, 0.9, Depth - 0.3),
            CF * CFrame.new(0, 1.12, 0),
            0.22
        )
        Kit.Rounded(
            Group,
            "Back",
            LookName,
            Vector3.new(Width - 1, 3.5, 1.1),
            CF * CFrame.new(0, 2.75, 2.2) * CFrame.Angles(math.rad(7), 0, 0),
            0.45
        )

        for _, Side: number in {-1, 1} do
            local X: number = Side * (Width / 2 - 0.65)
            Kit.Rounded(Group, "Arm", LookName, Vector3.new(1.2, 2.2, Depth - 0.2), CF * CFrame.new(X, 1.85, 0), 0.25)
            Kit.Turned(
                Group,
                "ArmRoll",
                LookName,
                {{1.3, 0}, {1.55, 0.14}, {1.55, 5.56}, {1.3, 5.7}},
                CF * CFrame.new(X + Side * 0.1, 2.95, 2.85) * CFrame.Angles(-math.pi / 2, 0, 0)
            )
            Kit.Turned(
                Group,
                "ArmTrim",
                LookName,
                {{0.95, 0}, {0.86, 0.05}},
                CF * CFrame.new(X + Side * 0.1, 2.95, -2.84) * CFrame.Angles(-math.pi / 2, 0, 0),
                Seam
            )
            Kit.Ball(Group, "ArmStud", "Brass", 0.16, CF * CFrame.new(X + Side * 0.1, 2.95, -2.9))
            Kit.Solid(Group, Vector3.new(1.4, 3.6, Depth), CF * CFrame.new(X, 1.8, 0))
        end

        for Index = 1, 4 do
            local X: number = (Index - 2.5) * 2.98
            local Tilt: number = Shuffle:NextNumber(-1.5, 1.5)
            local Cushion: CFrame = CF
                * CFrame.new(X, 1.98, -0.85)
                * CFrame.Angles(0, math.rad(Tilt * 0.6), math.rad(Tilt * 0.4))
            Kit.Rounded(Group, "SeatCushion", LookName, Vector3.new(2.94, 0.92, 4.1), Cushion, 0.34).CastShadow = false
            Kit.Rounded(
                Group,
                "SeatPiping",
                LookName,
                Vector3.new(2.97, 0.1, 4.13),
                Cushion * CFrame.new(0, 0.14, 0),
                0.04,
                Seam
            )
            local Pillow: CFrame = CF
                * CFrame.new(X + Tilt * 0.03, 3.5, 1.2)
                * CFrame.Angles(math.rad(15 + Tilt), 0, math.rad(Tilt))
            Kit.Rounded(Group, "BackCushion", LookName, Vector3.new(2.9, 2.3, 0.96), Pillow, 0.42).CastShadow = false
            Kit.Rounded(Group, "BackPiping", LookName, Vector3.new(2.93, 2.33, 0.1), Pillow, 0.04, Seam)

            if Index ~= Taken then
                Kit.Seat(Group, CF * CFrame.new(X, 2.36, -0.7))
            end
        end

        Kit.Solid(Group, Vector3.new(Width - 2.4, 2.1, Depth - 1), CF * CFrame.new(0, 1.05, -0.4))
        Kit.Solid(Group, Vector3.new(Width, 4.4, 1.2), CF * CFrame.new(0, 2.2, 2.3))

        return Group
    end

    local function ArmBlanket(Parent: Instance, CF: CFrame, Tint: Color3, Band: Color3): ()
        local Path: {Vector2} = {Vector2.new(-0.92, -0.62), Vector2.new(-0.94, -0.36), Vector2.new(-0.94, -0.1)}
        for Index = 0, 8 do
            local Angle: number = math.pi - Index * math.pi / 8
            table.insert(Path, Vector2.new(math.cos(Angle), math.sin(Angle)) * 0.89)
        end

        for _, Y: number in {-0.4, -0.8, -1.15, -1.5} do
            table.insert(Path, Vector2.new(0.9 + math.sin(Y * 3) * 0.04, Y))
        end

        Kit.Drape(Parent, "Blanket", "Cream", Path, 2.7, CF, Tint, Band)
    end

    local function BackBlanket(Parent: Instance, CF: CFrame, Tint: Color3, Band: Color3): ()
        local Path: {Vector2} = {
            Vector2.new(-1.42, -1.7),
            Vector2.new(-1.36, -1.35),
            Vector2.new(-1.22, -0.9),
            Vector2.new(-1.02, -0.3),
            Vector2.new(-0.72, 0.14),
            Vector2.new(-0.4, 0.24),
            Vector2.new(0.05, 0.3),
            Vector2.new(0.42, 0.28),
            Vector2.new(0.68, 0.05),
            Vector2.new(0.72, -0.5),
            Vector2.new(0.7, -1),
            Vector2.new(0.71, -1.4),
            Vector2.new(0.69, -1.8)
        }

        Kit.Drape(Parent, "Blanket", "Cream", Path, 3.2, CF, Tint, Band)
    end

    local function Pillow(Parent: Instance, CF: CFrame, Tint: Color3, Scale: number): ()
        Kit.Mesh(Parent, "ThrowPillow", "ThrowPillow", Vector3.new(1.9, 1.75, 0.95) * Scale, CF, nil, Tint)
    end

    local SofaA: CFrame, SofaB: CFrame, SofaC: CFrame = At(-20, 13, 0), At(-20, -13, 180), At(4, 9, 180)
    local A: Model = Sofa("SofaA", "Boucle", Color3.fromRGB(176, 156, 126), SofaA, 4)
    ArmBlanket(A, SofaA * CFrame.new(-6.65, 2.95, -0.7) * CFrame.Angles(0, math.pi, 0), Wine, Cream)
    Pillow(A, SofaA * CFrame.new(-5.1, 2.35, 0.1) * CFrame.Angles(math.rad(20), math.rad(-22), 0), Green, 1)
    Pillow(
        A,
        SofaA * CFrame.new(-3.5, 2.35, 0.2) * CFrame.Angles(math.rad(22), math.rad(8), math.rad(5)),
        Color3.fromRGB(214, 170, 96),
        0.86
    )
    Pillow(
        A,
        SofaA * CFrame.new(5.6, 2.35, 0.3) * CFrame.Angles(math.rad(20), math.rad(20), 0),
        Color3.fromRGB(170, 62, 56),
        1
    )

    local B: Model = Sofa("SofaB", "Cognac", Color3.fromRGB(84, 52, 34), SofaB)
    BackBlanket(B, SofaB * CFrame.new(-3, 4.4, 2.1) * CFrame.Angles(0, math.pi / 2, 0), Green, Cream)
    Pillow(
        B,
        SofaB * CFrame.new(-5.2, 2.35, 0.1) * CFrame.Angles(math.rad(20), math.rad(-22), 0),
        Color3.fromRGB(170, 62, 56),
        1
    )
    Pillow(
        B,
        SofaB * CFrame.new(5.2, 2.35, 0.1) * CFrame.Angles(math.rad(20), math.rad(22), 0),
        Color3.fromRGB(255, 244, 224),
        1
    )
    Pillow(B, SofaB * CFrame.new(3.7, 2.35, 0) * CFrame.Angles(math.rad(24), math.rad(-6), math.rad(-6)), Green, 0.86)

    local C: Model = Sofa("SofaC", "Velvet", Color3.fromRGB(44, 66, 50), SofaC)
    BackBlanket(C, SofaC * CFrame.new(3.4, 4.4, 2.1) * CFrame.Angles(0, math.pi / 2, 0), Cream, Wine)
    Pillow(
        C,
        SofaC * CFrame.new(-5.2, 2.35, 0.1) * CFrame.Angles(math.rad(20), math.rad(-22), 0),
        Color3.fromRGB(214, 170, 96),
        1
    )
    Pillow(
        C,
        SofaC * CFrame.new(5.3, 2.35, 0.1) * CFrame.Angles(math.rad(20), math.rad(20), 0),
        Color3.fromRGB(170, 62, 56),
        1
    )

    local Cat: Model = Kit.Group(Root, "Cat")
    Kit.Mesh(Cat, "Body", "Cat", 1.35, SofaA * CFrame.new(4.5, 2.4, -0.9) * CFrame.Angles(0, math.rad(25), 0))

    for _, Z: number in {5, -5} do
        local Frame: CFrame = At(-8, Z, 90 - Z * 2.4)
        local Chair: Model = Kit.Group(Root, "Armchair")
        Kit.Mesh(Chair, "Body", "Armchair", 1.06, Frame, nil, Color3.fromRGB(214, 132, 132))
        Kit.Seat(Chair, Frame * CFrame.new(0, 2.25, -0.5))
        Kit.Solid(Chair, Vector3.new(4.2, 2, 4), Frame * CFrame.new(0, 1, 0))
        Kit.Solid(Chair, Vector3.new(4.2, 5.4, 1), Frame * CFrame.new(0, 2.7, 1.9))
        Kit.Solid(Chair, Vector3.new(0.7, 3.2, 3.6), Frame * CFrame.new(-1.8, 1.6, 0))
        Kit.Solid(Chair, Vector3.new(0.7, 3.2, 3.6), Frame * CFrame.new(1.8, 1.6, 0))
        Pillow(
            Chair,
            Frame * CFrame.new(0.2, 2.3, 0.7) * CFrame.Angles(math.rad(14), 0, math.rad(3)),
            Z > 0 and Color3.fromRGB(170, 62, 56) or Color3.fromRGB(255, 244, 224),
            0.82
        )
    end

    local function Rug(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Rug")
        local Border: {any}, Diamonds: {any}, Hearts: {any}, Fringe: {any} = {}, {}, {}, {}
        local Quarter: CFrame = CFrame.Angles(0, math.pi / 4, 0)

        Kit.Block(Group, "Pile", "Wine", Vector3.new(25.2, 0.18, 21.2), CF * CFrame.new(0, 0.09, 0))
        for _, Inset: number in {0.7, 2.6} do
            local Long: number, Wide: number = 25.2 - Inset * 2, 21.2 - Inset * 2
            for _, Side: number in {-1, 1} do
                table.insert(Border, {
                    Size = Vector3.new(Long, 0.2, 0.28),
                    Frame = CFrame.new(0, 0.11, Side * Wide / 2)
                })
                table.insert(Border, {
                    Size = Vector3.new(0.28, 0.2, Wide - 0.29),
                    Frame = CFrame.new(Side * Long / 2, 0.11, 0)
                })
            end
        end

        for Index = -5, 5 do
            for _, Side: number in {-1, 1} do
                table.insert(Border, {
                    Size = Vector3.new(0.86, 0.2, 0.86),
                    Frame = CFrame.new(Index * 2.04, 0.11, Side * 8.95) * Quarter
                })
                if math.abs(Index) < 5 then
                    table.insert(Border, {
                        Size = Vector3.new(0.86, 0.2, 0.86),
                        Frame = CFrame.new(Side * 10.95, 0.11, Index * 1.86) * Quarter
                    })
                end
            end
        end

        for X = -1, 1 do
            for Z = -1, 1 do
                local Even: boolean = (X + Z) % 2 == 0
                local Middle: CFrame = CFrame.new(X * 6, 0.12, Z * 4.7) * Quarter
                table.insert(Diamonds, {Size = Vector3.new(3.5, 0.2, 3.5), Frame = Middle})
                table.insert(Border, {Size = Vector3.new(2.5, 0.24, 2.5), Frame = Middle})
                table.insert(Hearts, {Size = Vector3.new(1.7, 0.29, 1.7), Frame = Middle})
                table.insert(Even and Diamonds or Border, {Size = Vector3.new(0.8, 0.33, 0.8), Frame = Middle})
            end
        end

        for X = -1, 2 do
            for Z = -1, 2 do
                table.insert(Border, {
                    Size = Vector3.new(0.9, 0.2, 0.9),
                    Frame = CFrame.new(X * 6 - 3, 0.11, Z * 4.7 - 2.35) * Quarter
                })
            end
        end

        for Index = -26, 26 do
            for _, Side: number in {-1, 1} do
                table.insert(Fringe, {
                    Size = Vector3.new(0.62, 0.07, 0.14),
                    Frame = CFrame.new(Side * 12.86, 0.05, Index * 0.4)
                        * CFrame.Angles(0, math.sin(Index * 2.1) * 0.22, 0)
                })
            end
        end

        Kit.Merge(Group, "Border", "Cream", Border, CF, "RugBorder").CastShadow = false
        Kit.Merge(Group, "Diamonds", "Forest", Diamonds, CF, "RugDiamonds").CastShadow = false
        Kit.Merge(Group, "Hearts", "Wine", Hearts, CF, "RugHearts").CastShadow = false
        Kit.Merge(Group, "Fringe", "Cream", Fringe, CF, "RugFringe").CastShadow = false
    end

    local function Chess(Parent: Instance, CF: CFrame): ()
        local Group: Model = Kit.Group(Parent, "Chess")
        local Profiles: {[string]: {{number}}} = {
            P = {
                {0.17, 0},
                {0.17, 0.03},
                {0.07, 0.06},
                {0.06, 0.14},
                {0.11, 0.15},
                {0.05, 0.17},
                {0.1, 0.2},
                {0.1, 0.23},
                {0.05, 0.26}
            },
            R = {{0.19, 0}, {0.19, 0.04}, {0.11, 0.08}, {0.1, 0.22}, {0.16, 0.24}, {0.16, 0.31}},
            B = {
                {0.18, 0},
                {0.18, 0.04},
                {0.08, 0.08},
                {0.06, 0.22},
                {0.13, 0.23},
                {0.06, 0.25},
                {0.12, 0.3},
                {0.03, 0.4}
            },
            Q = {
                {0.2, 0},
                {0.2, 0.04},
                {0.09, 0.09},
                {0.07, 0.3},
                {0.14, 0.31},
                {0.08, 0.33},
                {0.17, 0.43},
                {0.04, 0.46}
            },
            K = {
                {0.2, 0},
                {0.2, 0.04},
                {0.1, 0.09},
                {0.08, 0.32},
                {0.15, 0.33},
                {0.09, 0.35},
                {0.15, 0.45},
                {0.04, 0.47},
                {0.04, 0.55}
            },
            N = {{0.18, 0}, {0.18, 0.04}, {0.12, 0.08}, {0.1, 0.13}}
        }

        local Ranks: {string} = {"R1BQK2R", "PPPP1PPP", "5N2", "2B1P3", "2b1p3", "2n5", "pppp1ppp", "r1bqk1nr"}
        local Squares: {any} = {}
        local Dark: Color3, Light: Color3 = Color3.fromRGB(62, 34, 24), Color3.fromRGB(222, 194, 148)

        Kit.Rounded(Group, "Board", "Walnut", Vector3.new(2.5, 0.16, 2.5), CF * CFrame.new(0, 0.08, 0), 0.04)
        Kit.Block(Group, "Field", "Pine", Vector3.new(2.08, 0.04, 2.08), CF * CFrame.new(0, 0.155, 0), Light)
        for Index = 0, 63 do
            if (Index + Index // 8) % 2 == 0 then
                table.insert(Squares, {
                    Size = Vector3.new(0.255, 0.04, 0.255),
                    Frame = CFrame.new((Index % 8 - 3.5) * 0.26, 0.165, (3.5 - Index // 8) * 0.26)
                })
            end
        end

        Kit.Merge(Group, "Squares", "Walnut", Squares, CF, "ChessSquares", Dark)
        for Rank: number, Line: string in Ranks do
            local File: number = 0
            for Letter: string in string.gmatch(Line, ".") do
                local Gap: number? = tonumber(Letter)
                if Gap then
                    File += Gap
                    continue
                end

                local White: boolean = Letter == string.upper(Letter)
                local Frame: CFrame = CF
                    * CFrame.new((File - 3.5) * 0.26, 0.185, (4.5 - Rank) * 0.26)
                    * CFrame.Angles(0, White and 0 or math.pi, 0)
                Kit.Turned(Group, "Piece", "Pine", Profiles[string.upper(Letter)], Frame, White and Light or Dark)
                if string.upper(Letter) == "N" then
                    Kit.Merge(Group, "Knight", "Pine", {
                        {
                            Size = Vector3.new(0.08, 0.2, 0.1),
                            Frame = CFrame.new(0, 0.2, 0.01) * CFrame.Angles(-0.25, 0, 0)
                        },
                        {
                            Size = Vector3.new(0.07, 0.08, 0.17),
                            Frame = CFrame.new(0, 0.28, -0.05) * CFrame.Angles(-0.35, 0, 0)
                        },
                        {Size = Vector3.new(0.06, 0.06, 0.04), Frame = CFrame.new(0, 0.34, 0.03)}
                    }, Frame, "ChessKnight", White and Light or Dark)
                end

                File += 1
            end
        end
    end

    local function CoffeeTable(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "CoffeeTable")
        local Boards: {any} = {}
        for Index = -2, 2 do
            table.insert(Boards, {
                Size = Vector3.new(8.6 - Index % 2 * 0.12, 0.34, 0.98),
                Frame = CFrame.new(Index % 2 * 0.05, 1.66, Index)
            })
        end

        Kit.Merge(Group, "Top", "Oak", Boards, CF, "CoffeeTop")
        for _, Side: number in {-1, 1} do
            Kit.Rounded(
                Group,
                "Batten",
                "Walnut",
                Vector3.new(0.5, 0.24, 4.6),
                CF * CFrame.new(Side * 3.3, 1.38, 0),
                0.06
            )
            for _, Z: number in {-1.8, 1.8} do
                Kit.Turned(
                    Group,
                    "Leg",
                    "Walnut",
                    {{0.4, 0}, {0.5, 0.1}, {0.36, 0.2}, {0.6, 0.7}, {0.42, 0.95}, {0.6, 1.05}, {0.6, 1.3}},
                    CF * CFrame.new(Side * 3.3, 0, Z)
                )
            end
        end

        Kit.Rounded(Group, "Shelf", "Oak", Vector3.new(6.8, 0.16, 3.7), CF * CFrame.new(0, 0.5, 0), 0.05)
        for Index = 1, 4 do
            Kit.Rounded(
                Group,
                "Magazine",
                "Paper",
                Vector3.new(1.5, 0.08, 1.1),
                CF * CFrame.new(-1.9 + Index * 0.03, 0.54 + Index * 0.08, 0.3) * CFrame.Angles(0, Index * 0.3, 0),
                0.02,
                Color3.fromHSV(Index * 0.23 % 1, 0.4, 0.55)
            )
        end

        Kit.Mesh(Group, "Blanket", "FoldedBlanket", 0.95, CF * CFrame.new(1.7, 0.58, 0.1) * CFrame.Angles(0, 0.1, 0))
        Kit.Solid(Group, Vector3.new(8.6, 1.84, 5), CF * CFrame.new(0, 0.92, 0))

        local Top: CFrame = CF * CFrame.new(0, 1.83, 0)
        Chess(Group, Top * CFrame.new(-2.2, 0, 0) * CFrame.Angles(0, math.rad(94), 0))
        Kit.Cookies(Group, Top * CFrame.new(1.1, 0, -0.3))
        for Index: number, Spot: Vector3 in
            {
                Vector3.new(-3.6, 0, -1.9),
                Vector3.new(-0.4, 0, 1.8),
                Vector3.new(2.9, 0, -1.6),
                Vector3.new(3.4, 0, 1.5)
            }
        do
            Kit.Tube(Group, "Coaster", "Cognac", 0.05, 0.86, Top * CFrame.new(Spot.X, 0.025, Spot.Z))
            Kit.Mesh(
                Group,
                "Mug",
                "Mug",
                0.95,
                Top * CFrame.new(Spot.X, 0.05, Spot.Z) * CFrame.Angles(0, Index * 1.7, 0)
            )
        end

        Kit.Rounded(
            Group,
            "Tray",
            "Brass",
            Vector3.new(1.7, 0.08, 0.8),
            Top * CFrame.new(1.3, 0.04, 1.7) * CFrame.Angles(0, 0.12, 0),
            0.03
        )
        for Index: number, Height: number in {0.7, 0.45, 0.58} do
            local Base: CFrame = Top * CFrame.new(1.3, 0.08, 1.7) * CFrame.Angles(0, 0.12, 0)
            local Candle: CFrame = Base * CFrame.new(Index * 0.5 - 1, 0, 0)
            Kit.Turned(Group, "Candle", "Wax", {{0.36, 0}, {0.36, Height - 0.03}, {0.28, Height}}, Candle)
            Kit.Tube(Group, "Wick", "Black", 0.08, 0.03, Candle * CFrame.new(0, Height + 0.03, 0))
            Kit.Turned(
                Group,
                "Flame",
                "Glow",
                {{0.03, 0}, {0.11, 0.08}, {0.09, 0.15}, {0.02, 0.3}},
                Candle * CFrame.new(0, Height + 0.05, 0)
            )
        end
    end

    local function SideTable(Name: string, CF: CFrame): Model
        local Group: Model = Kit.Group(Root, Name)
        Kit.Turned(Group, "Top", "Walnut", {{2.3, 2.36}, {2.5, 2.42}, {2.5, 2.52}, {2.36, 2.58}}, CF)
        Kit.Turned(
            Group,
            "Stem",
            "Walnut",
            {{0.9, 0.5}, {0.4, 0.7}, {0.3, 1.1}, {0.5, 1.4}, {0.28, 1.6}, {0.34, 2.1}, {0.8, 2.36}},
            CF
        )
        for Index = 1, 3 do
            Kit.Rounded(
                Group,
                "Leg",
                "Walnut",
                Vector3.new(0.26, 0.26, 1.3),
                CF
                    * CFrame.Angles(0, Index * math.pi * 2 / 3, 0)
                    * CFrame.new(0, 0.34, -0.7)
                    * CFrame.Angles(math.rad(-22), 0, 0),
                0.08
            )
        end

        Kit.Solid(Group, Vector3.new(2, 2.58, 2), CF * CFrame.new(0, 1.29, 0))

        return Group
    end

    local function TableLamp(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "TableLamp")
        Kit.Turned(
            Group,
            "Base",
            "Ceramic",
            {{0.8, 0}, {0.86, 0.06}, {0.5, 0.14}, {0.94, 0.5}, {0.9, 0.8}, {0.36, 1.16}, {0.3, 1.26}},
            CF,
            Color3.fromRGB(58, 84, 66)
        )
        Kit.Tube(Group, "Neck", "Brass", 0.5, 0.12, CF * CFrame.new(0, 1.5, 0))
        local Bulb: BasePart = Kit.Ball(Group, "Bulb", "Glow", 0.4, CF * CFrame.new(0, 1.85, 0))
        Kit.Shade(Group, 2, 1.2, 1.3, CF * CFrame.new(0, 1.4, 0))
        Kit.Ball(Group, "Finial", "Brass", 0.16, CF * CFrame.new(0, 2.8, 0))
        Kit.Light(Bulb, 0.8, 15, false)
    end

    local function FloorLamp(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "FloorLamp")
        for Index = 0, 2 do
            local Turn: CFrame = CF * CFrame.Angles(0, Index * math.pi * 2 / 3 + 0.4, 0)
            Kit.Rod(
                Group,
                "Leg",
                "Walnut",
                (Turn * CFrame.new(0, 0, -1.35)).Position,
                (Turn * CFrame.new(0, 4.6, -0.12)).Position,
                0.2
            )
        end

        Kit.Turned(
            Group,
            "Hub",
            "Brass",
            {{0.34, 4.4}, {0.5, 4.5}, {0.5, 4.7}, {0.16, 4.8}, {0.12, 5.5}},
            CF
        )
        local Bulb: BasePart = Kit.Ball(Group, "Bulb", "Glow", 0.5, CF * CFrame.new(0, 5.8, 0))
        Kit.Shade(Group, 2.7, 1.9, 1.7, CF * CFrame.new(0, 5.1, 0))
        Kit.Rod(
            Group,
            "PullChain",
            "Brass",
            (CF * CFrame.new(0.5, 5.1, 0.3)).Position,
            (CF * CFrame.new(0.5, 4.5, 0.3)).Position,
            0.04
        )
        Kit.Ball(Group, "PullBall", "Brass", 0.12, CF * CFrame.new(0.5, 4.46, 0.3))
        Kit.Light(Bulb, 1.2, 18, false)
        Kit.Solid(Group, Vector3.new(1, 6, 1), CF * CFrame.new(0, 3, 0))
    end

    local function SofaTable(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "SofaTable")
        Kit.Rounded(Group, "Top", "Walnut", Vector3.new(9.6, 0.22, 1.3), CF * CFrame.new(0, 3.2, 0), 0.07)
        Kit.Rounded(Group, "Shelf", "Walnut", Vector3.new(8.8, 0.16, 1.1), CF * CFrame.new(0, 0.8, 0), 0.05)
        Kit.Rounded(Group, "Apron", "Walnut", Vector3.new(9, 0.4, 1.06), CF * CFrame.new(0, 2.92, 0), 0.05)
        for _, X: number in {-4.3, 4.3} do
            for _, Z: number in {-0.42, 0.42} do
                Kit.Turned(
                    Group,
                    "Leg",
                    "Walnut",
                    {{0.28, 0}, {0.34, 0.08}, {0.24, 0.2}, {0.36, 1.4}, {0.26, 2.4}, {0.36, 2.72}, {
                        0.36,
                        3.1
                    }},
                    CF * CFrame.new(X, 0, Z)
                )
            end
        end

        Kit.Mesh(Group, "Globe", "Globe", 0.85, CF * CFrame.new(-3.6, 3.31, 0) * CFrame.Angles(0, 0.5, 0))
        Kit.Mesh(Group, "Books", "BookStack", 0.78, CF * CFrame.new(-1.9, 3.31, 0) * CFrame.Angles(0, 0.15, 0))
        Kit.Mesh(Group, "Ivy", "Ivy", 0.66, CF * CFrame.new(3.6, 3.31, 0))
        Kit.Mesh(Group, "Lantern", "Lantern", 0.8, CF * CFrame.new(2, 3.31, 0))
        Kit.Mesh(Group, "Blanket", "FoldedBlanket", 0.7, CF * CFrame.new(-2.6, 0.88, 0))
        Kit.Mesh(Group, "Books", "BookStack", 0.8, CF * CFrame.new(0.4, 0.88, 0) * CFrame.Angles(0, -0.2, 0))
        Kit.Yarn(Group, CF * CFrame.new(2.8, 0.88, 0), 0.68)
        Kit.Solid(Group, Vector3.new(9.4, 3.3, 1.1), CF * CFrame.new(0, 1.65, 0))
    end

    Rug(CFrame.new(-20, Kit.Floor, 0))
    CoffeeTable(CFrame.new(-21, Kit.Floor + 0.18, 0))

    SofaTable(At(4, 5.2, 0))

    local TableA: Model = SideTable("SideTableA", At(-29.3, 13.2, 0))
    TableLamp(At(-29.3, 13.2, 0) * CFrame.new(-0.2, 2.58, 0.2))
    Kit.Mesh(TableA, "Mug", "Mug", 0.95, At(-29.3, 13.2, 0) * CFrame.new(0.6, 2.58, -0.7))

    local TableB: Model = SideTable("SideTableB", At(-7.4, -9.6, 0))
    Kit.Mesh(TableB, "Mug", "Mug", 0.95, At(-7.4, -9.6, 60) * CFrame.new(0.5, 2.58, 0.4))
    Kit.Mesh(TableB, "Books", "BookStack", 0.7, At(-7.4, -9.6, 20) * CFrame.new(-0.3, 2.58, -0.3))
    FloorLamp(At(-29.4, -13.4, 0))
    Kit.Yarn(Root, At(-10.6, -13.2, 40), 1.1)
    Kit.Slippers(Root, At(-18.6, 8.9, 160) * CFrame.new(0, 0.18, 0))

    for _, Z: number in {-5.4, 5.4} do
        local Frame: CFrame = At(-28.6, Z, 90) * CFrame.new(0, 0.18, 0)
        local Pouf: Model = Kit.Group(Root, "Pouf")
        Kit.Mesh(Pouf, "Body", "Pouf", Vector3.new(3, 1.3, 3), Frame)
        Kit.Seat(Pouf, Frame * CFrame.new(0, 1.25, 0))
        Kit.Solid(Pouf, Vector3.new(2.4, 0.9, 2.4), Frame * CFrame.new(0, 0.45, 0))
    end

    Kit.Finish(Root)
end