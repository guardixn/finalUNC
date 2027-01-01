-- The furniture of the small cabin across the lake. The walls are in Outside/House.luau
return function(Kit: any): ()
    local Root: Folder = Kit.Area("Cottage", false)
    local Center: Vector3 = workspace.Outside.SecondCabin:GetAttribute("Center")
    local Base: CFrame = CFrame.new(Center) * CFrame.Angles(0, math.rad(-14), 0)
    local Wine: Color3, Green: Color3 = Color3.fromRGB(150, 44, 40), Color3.fromRGB(50, 84, 60)

    local function At(X: number, Z: number, Yaw: number): CFrame
        return Base * CFrame.new(X, 0, Z) * CFrame.Angles(0, math.rad(Yaw), 0)
    end

    local function Stove(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Stove")
        Kit.Rounded(Group, "Stone", "Clay", Vector3.new(5, 0.3, 4), CF * CFrame.new(0, 0.15, 0), 0.08, Color3.fromRGB(104, 100, 98))
        Kit.Rounded(Group, "Body", "Iron", Vector3.new(3.2, 3, 2.4), CF * CFrame.new(0, 2.3, 0), 0.18)
        Kit.Rounded(Group, "Plate", "Iron", Vector3.new(3.6, 0.24, 2.8), CF * CFrame.new(0, 3.9, 0), 0.09)
        Kit.Rounded(Group, "Door", "Iron", Vector3.new(2.1, 1.7, 0.16), CF * CFrame.new(0, 2.3, -1.24), 0.06, Color3.fromRGB(56, 53, 53))
        local Fire: BasePart = Kit.Block(Group, "Glow", "Glow", Vector3.new(1.5, 1.05, 0.06), CF * CFrame.new(0, 2.35, -1.33), Color3.fromRGB(255, 88, 20))
        for Index = -2, 2 do
            Kit.Block(Group, "Bar", "Iron", Vector3.new(0.08, 1.1, 0.06), CF * CFrame.new(Index * 0.3, 2.35, -1.37))
        end

        Kit.Tube(Group, "Pipe", "Iron", 13.6, 0.8, CF * CFrame.new(0, 10.7, 0.4))
        Kit.Tube(Group, "PipeRing", "Brass", 0.16, 0.94, CF * CFrame.new(0, 5, 0.4))
        for _, X: number in {-1.3, 1.3} do
            Kit.Turned(Group, "Foot", "Iron", {{0.2, 0.3}, {0.36, 0.84}}, CF * CFrame.new(X, 0, -0.8))
            Kit.Turned(Group, "Foot", "Iron", {{0.2, 0.3}, {0.36, 0.84}}, CF * CFrame.new(X, 0, 0.8))
        end

        Kit.Mesh(Group, "Kettle", "Kettle", 0.8, CF * CFrame.new(0.8, 4.02, -0.5) * CFrame.Angles(0, 0.7, 0))
        Kit.Light(Fire, 1.1, 18, false).Color = Color3.fromRGB(255, 140, 64)
        Kit.Solid(Group, Vector3.new(4, 4.2, 3.2), CF * CFrame.new(0, 2.1, 0))
    end

    local function Tree(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "SmallTree")
        Kit.Tube(Group, "Trunk", "Dark", 1.2, 0.5, CF * CFrame.new(0, 0.6, 0))
        for Index: number, v: {number} in {{4.4, 1, 2.6}, {3.5, 2.6, 2.3}, {2.6, 4.1, 2}, {1.6, 5.4, 1.7}} do
            Kit.Turned(
                Group,
                "Green",
                "Forest",
                {{v[1], 0}, {v[1] * 0.92, 0.2}, {0.2, v[3]}},
                CF * CFrame.new(0, v[2], 0) * CFrame.Angles(0, Index, 0),
                Color3.fromRGB(36, 74 + Index * 5, 52)
            )
        end

        for Index = 0, 15 do
            local High: number, Turn: number = 1.35 + Index * 0.32, Index * 2.4
            local Wide: number = 2.05 - Index * 0.115
            local Ball: CFrame = CF * CFrame.new(math.cos(Turn) * Wide, High, math.sin(Turn) * Wide)
            if Index % 3 == 0 then
                Kit.Ball(Group, "Light", "Glow", 0.16, Ball)
            else
                Kit.Ball(Group, "Bauble", "Wax", 0.34, Ball, Index % 3 == 1 and Wine or Color3.fromRGB(214, 164, 66))
            end
        end

        Kit.Ball(Group, "Star", "Glow", 0.5, CF * CFrame.new(0, 7.2, 0), Color3.fromRGB(255, 206, 110))
        Kit.Solid(Group, Vector3.new(2.4, 6, 2.4), CF * CFrame.new(0, 3, 0))
        for Index: number, v: {number} in {{-2, -1.6, 1.3}, {-2.5, 0.3, 1}, {-0.9, -2.6, 1.1}} do
            local Size: number = v[3]
            local Box: CFrame = CF * CFrame.new(v[1], Size * 0.4, v[2]) * CFrame.Angles(0, Index * 0.7, 0)
            local Paper: Color3 = ({Wine, Green, Color3.fromRGB(226, 208, 176)})[Index]
            local Ribbon: Color3 = Index == 3 and Wine or Color3.fromRGB(226, 186, 96)
            Kit.Rounded(Group, "Present", "Wax", Vector3.new(Size, Size * 0.8, Size), Box, 0.05, Paper)
            Kit.Block(Group, "Ribbon", "Wax", Vector3.new(Size * 1.02, Size * 0.82, 0.16), Box, Ribbon)
            Kit.Block(Group, "Ribbon", "Wax", Vector3.new(0.16, Size * 0.82, Size * 1.02), Box, Ribbon)
        end
    end

    local function Rug(CF: CFrame, Size: Vector3): ()
        local Group: Model = Kit.Group(Root, "Rug")
        for Index: number, Look: string in {"Wine", "Cream", "Forest", "Wine"} do
            local Less: number = (Index - 1) * 0.7
            Kit.Block(
                Group,
                "Pile",
                Look,
                Vector3.new(Size.X - Less, 0.08 + Index * 0.02, Size.Z - Less),
                CF * CFrame.new(0, 0.04 + Index * 0.01, 0)
            )
        end
    end

    local function Bed(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Bed")
        Kit.Mesh(Group, "Body", "Bed", 1.08, CF, nil, Color3.fromRGB(236, 206, 190))
        Kit.Seat(Group, CF * CFrame.new(-2.15, 2.5, -1.6) * CFrame.Angles(0, math.pi / 2, 0))
        Kit.Solid(Group, Vector3.new(5.2, 2.2, 7.8), CF * CFrame.new(0, 1.1, 0))
    end

    local function Armchair(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Armchair")
        Kit.Mesh(Group, "Body", "Armchair", Vector3.new(4.3, 5.76, 4.2), CF, nil, Color3.fromRGB(150, 176, 190))
        Kit.Seat(Group, CF * CFrame.new(0, 2.25, -1.22))
        Kit.Solid(Group, Vector3.new(4.2, 2, 3.3), CF * CFrame.new(0, 1, 0))
        Kit.Solid(Group, Vector3.new(4.2, 5.4, 1), CF * CFrame.new(0, 2.7, 1.5))
        Kit.Mesh(Group, "Pillow", "ThrowPillow", Vector3.new(1.6, 1.45, 0.8), CF * CFrame.new(0.2, 2.3, 0.5) * CFrame.Angles(math.rad(14), 0, 0), nil, Color3.fromRGB(170, 62, 56))
    end

    local function Shelf(CF: CFrame): ()
        local Group: Model = Kit.Group(Root, "Shelf")
        Kit.Rounded(Group, "Board", "Oak", Vector3.new(6, 0.22, 1.2), CF, 0.07)
        for _, X: number in {-2.4, 2.4} do
            Kit.Block(Group, "Bracket", "Walnut", Vector3.new(0.2, 0.7, 0.9), CF * CFrame.new(X, -0.42, 0.1))
        end

        Kit.Mesh(Group, "Cup", "Mug", 0.9, CF * CFrame.new(-2.2, 0.11, 0))
        Kit.Mesh(Group, "Cup", "Mug", 0.9, CF * CFrame.new(-1.2, 0.11, 0.1) * CFrame.Angles(0, 1.4, 0))
        Kit.Mesh(Group, "Books", "BookStack", 0.8, CF * CFrame.new(0.3, 0.11, 0))
        Kit.Mesh(Group, "Ivy", "Ivy", 0.6, CF * CFrame.new(2, 0.11, 0))
    end

    local function Beams(): ()
        local Group: Model = Kit.Group(Root, "Beams")
        for _, X: number in {-5.6, 5.6} do
            Kit.Rounded(Group, "Beam", "Dark", Vector3.new(0.8, 0.8, 16.6), At(X, 0, 0) * CFrame.new(0, 10.4, 0), 0.12)
            for Index = 0, 12 do
                local Z: number = -7.2 + Index * 1.2
                Kit.Ball(Group, "Light", "Glow", 0.16, At(X, Z, 0) * CFrame.new(0, 9.75 - math.abs(math.sin(Index * math.pi / 3)) * 0.3, 0))
            end
        end

        local Hook: CFrame = At(0, 0, 0) * CFrame.new(0, 8.3, 0)
        Kit.Rounded(Group, "Beam", "Dark", Vector3.new(11.6, 0.6, 0.6), At(0, 0, 0) * CFrame.new(0, 10.6, 0), 0.1)
        Kit.Tube(Group, "Cord", "Iron", 1.2, 0.06, Hook * CFrame.new(0, 1.8, 0))
        local Lantern: BasePart = Kit.Mesh(Group, "Hanging", "Lantern", 0.75, Hook * CFrame.new(0, -0.3, 0))
        Kit.Light(Lantern, 0.9, 24, false)
    end

    Beams()
    Stove(At(7, -5.4, 180))
    Rug(At(5.6, 0.4, 0), Vector3.new(8, 0, 6))
    Armchair(At(4.4, 1.5, -20))
    Armchair(At(9, 1.2, 25))
    Tree(At(9.8, 5.6, 0))
    Kit.Mesh(Root, "Telescope", "Telescope", 1.05, At(4.8, 5.6, 190))
    Bed(At(-7.5, -4.9, 90))
    Kit.ChessTable(Root, At(-6.6, 3.7, 90))
    Shelf(At(-2.2, -7.1, 180) * CFrame.new(0, 6.4, 0))
    Shelf(At(1.6, -7.1, 180) * CFrame.new(0, 4.4, 0))
    Kit.Bookcase(Root, 113, At(11, -1.4, 90), 4.4, 2)
    Kit.Mesh(Root, "Monstera", "Monstera", 0.9, At(-0.2, -6.4, 30))
    Kit.Fur(Root, At(-6.6, -0.6, 0), 1.1)
    Kit.Mesh(Root, "Boots", "Boots", 0.9, At(3.2, 6.9, 180))
    Kit.Mesh(Root, "Blanket", "FoldedBlanket", 1, At(-5, -5, 90) * CFrame.new(0, 2.6, 0))
    Kit.Finish(Root)
end
