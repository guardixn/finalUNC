local Fences: {{Vector3}} = {
    {
        Vector3.new(24, 0, -68),
        Vector3.new(31.5, 0, -66),
        Vector3.new(39, 0, -65.5),
        Vector3.new(46.5, 0, -66.5),
        Vector3.new(54, 0, -69),
        Vector3.new(61, 0, -73),
        Vector3.new(67.5, 0, -78)
    },
    {
        Vector3.new(-42, 0, -48),
        Vector3.new(-43, 0, -55.5),
        Vector3.new(-42.5, 0, -63),
        Vector3.new(-40, 0, -70),
        Vector3.new(-36, 0, -76.5)
    }
}
local Trails: {{any}} = {
    {0, 0.8, {Vector3.new(-24, 0, -58), Vector3.new(-18, 0, -57)}},
    {0, 0.8, {Vector3.new(-13, 0, -50), Vector3.new(-3, 0, -53), Vector3.new(5, 0, -60), Vector3.new(2, 0, -78)}},
    {
        0,
        0.55,
        {Vector3.new(-72, 0, -84), Vector3.new(-54, 0, -80), Vector3.new(-40, 0, -88), Vector3.new(-30, 0, -100)}
    },
    {0, 0.55, {Vector3.new(90, 0, -72), Vector3.new(66, 0, -70), Vector3.new(50, 0, -82), Vector3.new(44, 0, -98)}}
}
local Logs: {{number}} = {
    {-38, -104, 0.4},
    {55, -76, 1.9},
    {-58, -66, 2.6},
    {74, -100, 0.8},
    {-70, -120, 1.2},
    {38, -290, 1.4},
    {36, 44, 1.5},
    {-34, 47, 1.9}
}
local Animals: {{any}} = {
    {"Deer", 9, 56, -92, 200},
    {"Doe", 6.4, 66, -87, 250},
    {"Deer", 8.4, -62, -98, 120},
    {"Doe", 5.8, -55, -92, 80}
}
local RockCount: number = 26
local BushCount: number = 27

return function(Outside: any): string
    local Generator: Random = Random.new(Outside.Seed + 2)
    local Folder: Folder = Outside.Reset("Details")
    local Colors: {[string]: Color3} = Outside.Colors
    local Wood: Enum.Material, Snow: Enum.Material = Enum.Material.Wood, Enum.Material.Snow

    local function Roll(Low: number, High: number): number
        return Generator:NextNumber(Low, High)
    end

    local function GetFootprints(): PartOperation
        local Parts: {BasePart} = {}
        for _, v: {number} in
            {{-0.55, 0.3, 0.62}, {-0.52, -0.35, 0.5}, {0.55, 1.9, 0.62}, {0.52, 1.25, 0.5}}
        do
            local Print: PartOperation = Outside.Turn({{v[3], -0.06}, {v[3], 0.06}}, 8)
            Print.CFrame = CFrame.new(v[1], 0, v[2])
            table.insert(Parts, Print)
        end

        local Result: PartOperation = Outside.Join(Parts)
        Result.Name = "Footprints"
        Result.UsePartColor = true
        Result.Color = Colors.Print

        return Result
    end

    local function GetBush(): PartOperation
        local Parts: {BasePart} = {}
        for Index = 0, 14 do
            local Lean: number, Length: number = Index == 0 and 0 or Roll(0.2, 1), Roll(2.4, 4.2)
            local Turn: CFrame = CFrame.Angles(0, Index * 2.4, 0) * CFrame.Angles(Lean, 0, 0)
            local Twig: Part = Instance.new("Part")
            Twig.Color = Colors.DarkWood
            Twig.Size = Vector3.new(0.12, Length, 0.12)
            Twig.CFrame = Turn * CFrame.new(0, Length / 2 + Lean * 0.6, 0)

            local Cap: Part = Instance.new("Part")
            Cap.Color = Colors.Snow
            Cap.Size = Vector3.new(0.18, Length * 0.4, 0.1)
            Cap.CFrame = Twig.CFrame * CFrame.new(0, Length * 0.2, -0.12)

            table.insert(Parts, Twig)
            table.insert(Parts, Cap)
        end

        local Result: PartOperation = Outside.Join(Parts)
        Result.Name = "Bush"

        return Result
    end

    local Footprints: PartOperation, Bush: PartOperation = GetFootprints(), GetBush()

    local function AddTrail(Parent: Instance, Offset: number, Scale: number, Points: {Vector3}): ()
        local Left: number = 0
        for Index = 1, #Points - 1 do
            local Line: Vector3 = Points[Index + 1] - Points[Index]
            local Side: Vector3 = Vector3.new(Line.Z, 0, -Line.X).Unit * Offset
            while Left < Line.Magnitude do
                local Point: Vector3 = Points[Index] + Line.Unit * Left + Side
                local Yaw: number = math.atan2(Line.X, Line.Z) + Roll(-0.12, 0.12)
                local Shift: number = Roll(-0.25, 0.25)
                local Mark: PartOperation = Footprints:Clone()
                Mark.Size *= Vector3.new(Scale, 1, Scale)
                Mark.CFrame = Outside.Stand(Point.X + Shift, Point.Z, Yaw, 0.03, 1) * Footprints.CFrame
                Mark.Parent = Parent
                Left += 3.3 * Scale
            end
            Left -= Line.Magnitude
        end
    end

    local function AddPath(): ()
        local Path: Model = Outside.Group(Folder, "Path")
        AddTrail(Path, -1, 1, Outside.Path)
        AddTrail(Path, 1.1, 0.8, Outside.Path)
        for _, v: {any} in Trails do
            AddTrail(Path, v[1], v[2], v[3])
        end

        for Index = 1, #Outside.Path - 2 do
            local Line: Vector3 = Outside.Path[Index + 1] - Outside.Path[Index]
            local Side: number = Index % 2 * 2 - 1
            local Away: Vector3 = Vector3.new(Line.Z, 0, -Line.X).Unit * Side * 5.4
            local Point: Vector3 = Outside.Path[Index] + Line / 2 + Away
            local Base: CFrame = Outside.Stand(Point.X, Point.Z, math.atan2(Line.X, Line.Z), 0)
            Outside.AddLantern(Path, Base * CFrame.Angles(0, math.pi * (Side + 1) / 2, 0))
        end
    end

    local function AddFence(Points: {Vector3}): ()
        local Fence: Model = Outside.Group(Folder, "Fence")
        for Index, Point: Vector3 in Points do
            local Tilt: CFrame = CFrame.Angles(Roll(-0.09, 0.09), 0, Roll(-0.09, 0.09))
            local Base: CFrame = Outside.Stand(Point.X, Point.Z, Roll(0, 1), 0) * Tilt
            local Height: number = Roll(3.3, 3.9)
            local Middle: CFrame = Base * CFrame.new(0, Height / 2 - 0.5, 0) * Outside.Upright
            Outside.AddPole(Fence, "Post", Colors.Wood, Height + 1, 0.6, Middle)
            Outside.AddMound(Fence, Vector3.new(0.85, 0.5, 0.85), Base * CFrame.new(0, Height - 0.05, 0))

            if Index == #Points then
                continue
            end

            local Next: Vector3 = Outside.GetGround(Points[Index + 1].X, Points[Index + 1].Z)
            for _, Level: number in {1.3, 2.7} do
                local From: Vector3 = Base.Position + Vector3.new(0, Level + Roll(-0.2, 0.2), 0)
                local To: Vector3 = Next + Vector3.new(0, Level + Roll(-0.2, 0.2), 0)
                local Length: number, Rail: CFrame = (To - From).Magnitude, CFrame.lookAt((From + To) / 2, To)
                Outside.Add(Fence, "Rail", Wood, Colors.Wood, Vector3.new(0.3, 0.42, Length + 0.6), Rail)
                local Cover: CFrame = Rail * CFrame.new(0, 0.3, 0)
                Outside.Add(Fence, "Snow", Snow, Colors.Snow, Vector3.new(0.42, 0.22, Length * 0.88), Cover)
            end
        end
    end

    local function AddWoodPile(Base: CFrame): ()
        local Pile: Model = Outside.Group(Folder, "WoodPile")
        for _, X: number in {-5.4, 5.4} do
            for _, Z: number in {-1.5, 1.5} do
                local Post: CFrame = Base * CFrame.new(X, 2.1, Z)
                Outside.Add(Pile, "Post", Wood, Colors.DarkWood, Vector3.new(0.5, 5.4, 0.5), Post)
            end
        end
        for Level = 0, 3 do
            for Index = 0, 9 - Level % 2 do
                local Size: number, Spin: number = Roll(0.86, 1.04), Roll(0, 6)
                local X: number, Z: number = Index - 4.5 + Level % 2 / 2, Roll(-0.15, 0.15)
                local Log: CFrame = Base * CFrame.new(X, 0.5 + Level * 0.88, Z) * CFrame.Angles(0, math.pi / 2, Spin)
                Outside.AddPole(Pile, "Bark", Colors.Wood, 4.2, Size, Log)
                Outside.AddPole(Pile, "Core", Colors.CutWood, 4.28, Size * 0.8, Log)
            end
        end

        local Roof: CFrame = Base * CFrame.new(0, 4.9, 0) * CFrame.Angles(math.rad(8), 0, 0)
        Outside.Add(Pile, "Roof", Enum.Material.WoodPlanks, Colors.Wood, Vector3.new(12.6, 0.3, 5.6), Roof)
        for X = -4.4, 4.4, 2.2 do
            Outside.AddMound(Pile, Vector3.new(6, Roll(0.9, 1.2), 6), Roof * CFrame.new(X, 0.05, 0))
        end
        for X = -4, 4, 4 do
            Outside.AddMound(Pile, Vector3.new(7, 1.8, 4), Base * CFrame.new(X, -0.4, -2.4))
        end
        Outside.AddLantern(Pile, Outside.Stand(37, -49.5, math.rad(80), 0))
    end

    local function AddYard(): ()
        local Yard: Model = Outside.Group(Folder, "Yard")
        Outside.Place(Yard, "Snowman", 8, 1, Outside.Stand(-14, -56, math.rad(200), 0.9)).CastShadow = true
        Outside.Place(Yard, "Snowman", 3.8, 1.05, Outside.Stand(-8.6, -55, math.rad(180), 0.4)).CastShadow = true
        Outside.Place(Yard, "Sled", 2.4, 1, Outside.Stand(1, -57, math.rad(150), 0.5, 1)).CastShadow = true
        Outside.Place(Yard, "Stump", 3.6, 1, Outside.Stand(31, -53, math.rad(60), 0.3)).CastShadow = true

        local Heap: CFrame = Outside.Stand(-20, -52.5, 0, -0.4)
        for _, v: {number} in {{0, 0, 0}, {1.1, 0, 0.2}, {0.5, 0, -0.9}, {0.5, 0.85, -0.25}} do
            local Spot: CFrame = Heap * CFrame.new(v[1], v[2], v[3])
            local Ball: Part = Outside.Add(Yard, "Snowball", Snow, Colors.Snow, Vector3.new(1.1, 1.1, 1.1), Spot)
            Ball.Shape = Enum.PartType.Ball
        end
        for Index = 1, 6 do
            local Base: CFrame = Outside.Stand(33.5 + Index % 3 * 1.5, -54.5 + Index * 0.9, Index * 1.7, -0.3)
            Outside.AddPole(Yard, "SplitLog", Colors.CutWood, 2.4, 0.85, Base)
        end
    end

    local function AddPorchSnow(): ()
        local Porch: Model = Outside.Group(Folder, "PorchSnow")
        for X = -34, 36, 4.6 do
            if math.abs(X + 26) < 5 then
                continue
            end

            local Edge: CFrame = CFrame.new(X + Roll(-1, 1), 3.55, Roll(-39.6, -38.9))
            local Drift: CFrame = CFrame.new(X + Roll(-1, 1), -0.4, Roll(-41.5, -40.5))
            Outside.AddMound(Porch, Vector3.new(Roll(5, 7.5), Roll(0.4, 1), Roll(1.8, 3)), Edge)
            Outside.AddMound(Porch, Vector3.new(Roll(7, 10), Roll(1.8, 3), Roll(5, 8)), Drift)
        end
    end

    local function AddWild(): ()
        local Wild: Model = Outside.Group(Folder, "Wild")

        local function GetShoreSpot(Angle: number, Gap: number): (number, number)
            local Line: Vector3 = Vector3.new(math.sin(Angle), 0, math.cos(Angle))
            local Point: Vector3 = Outside.Lake + Line * 60
            while Outside.GetShore(Point.X, Point.Z) < Gap do
                Point += Line
            end

            return Point.X, Point.Z
        end

        for Index = 1, RockCount do
            local Angle: number = Index / RockCount * math.pi * 2 + Roll(-0.09, 0.09)
            local X: number, Z: number = GetShoreSpot(Angle, Roll(2, 11))
            if Outside.GetPathDistance(X, Z) < 9 then
                continue
            end

            for Count = 0, Generator:NextInteger(0, 2) do
                local Height: number = Roll(1.6, 4.6) / (Count + 1)
                local SpotX: number, SpotZ: number = X + Roll(-3, 3) * Count, Z + Roll(-3, 3) * Count
                local Base: CFrame = Outside.Stand(SpotX, SpotZ, Roll(0, 6), Height * 0.3, 0.6)
                Outside.Place(Wild, "Rock", Height, Roll(0.9, 1.3), Base)
            end
        end

        for Index = 1, BushCount do
            local Angle: number = Index / BushCount * math.pi * 2 + Roll(-0.1, 0.1)
            local X: number, Z: number = GetShoreSpot(Angle, Roll(5, 26))
            if Outside.GetPathDistance(X, Z) < 8 or Outside.GetHouseDistance(X, Z) < 24 then
                continue
            end

            local Copy: PartOperation = Bush:Clone()
            local Scale: number = Roll(0.8, 1.5)
            Copy.Size *= Scale
            Copy.CFrame = Outside.Stand(X, Z, Roll(0, 6), 0.3) * CFrame.new(Bush.Position * Scale)
            Copy.Parent = Wild
            Outside.AddMound(Wild, Vector3.new(4.5, 1.1, 4.5), Outside.Stand(X, Z, 0, 0.4))
        end

        for _, v: {number} in Logs do
            Outside.Place(Wild, "Log", 3.4, 1, Outside.Stand(v[1], v[2], v[3], 0.7, 1)).CastShadow = true
        end
    end

    AddPath()
    for _, v: {Vector3} in Fences do
        AddFence(v)
    end
    AddWoodPile(Outside.Stand(44, -53, math.rad(-12), 0))
    AddYard()
    AddPorchSnow()
    AddWild()

    local Herd: Model = Outside.Group(Folder, "Deer")
    for _, v: {any} in Animals do
        Outside.Place(Herd, v[1], v[2], 1, Outside.Stand(v[3], v[4], math.rad(v[5]), 0.2)).CastShadow = true
    end
    Outside.Finish(Folder)

    return `{#Folder:GetDescendants()} instances`
end