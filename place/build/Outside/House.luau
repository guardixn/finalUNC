return function(Outside: any): string
    local Generator: Random = Random.new(Outside.Seed + 3)
    local Folder: Folder = Outside.Reset("SecondCabin")
    local Base: CFrame = CFrame.new(Outside.House) * CFrame.Angles(0, math.rad(-14), 0)
    local Colors: {[string]: Color3} = Outside.Colors
    local Planks: Enum.Material, Wood: Enum.Material = Enum.Material.WoodPlanks, Enum.Material.Wood
    local Stone: Enum.Material, Snow: Enum.Material = Enum.Material.Slate, Enum.Material.Snow

    local function Add(Name: string, Material: Enum.Material, Color: Color3, Size: Vector3, Position: CFrame): Part
        return Outside.Add(Folder, Name, Material, Color, Size, Base * Position)
    end

    Add("Base", Stone, Colors.Stone, Vector3.new(27, 4, 19), CFrame.new(0, -0.8, 0))
    Add("Walls", Planks, Colors.Wood, Vector3.new(25, 10, 17), CFrame.new(0, 6, 0))
    for Level = 0, 4 do
        for _, Side: number in {-1, 1} do
            local Turned: CFrame = CFrame.new(Side * 12.6, 2.6 + Level * 2.1, 0) * CFrame.Angles(0, math.pi / 2, 0)
            Outside.AddPole(
                Folder,
                "Log",
                Colors.DarkWood,
                27.5,
                1.1,
                Base * CFrame.new(0, 2 + Level * 2.1, Side * 8.6)
            )
            Outside.AddPole(Folder, "Log", Colors.DarkWood, 19.5, 1.1, Base * Turned)
        end
    end

    for _, Side: number in {-1, 1} do
        local Facing: CFrame = CFrame.Angles(0, math.pi / 2 + math.pi / 2 * Side, 0)
        local Slope: CFrame = CFrame.new(0, 19, 0) * Facing * CFrame.Angles(math.rad(40), 0, 0)
        Add("Roof", Planks, Colors.DarkWood, Vector3.new(31, 0.6, 15), Slope * CFrame.new(0, 0, 7.5))
        Add("RoofSnow", Snow, Colors.Snow, Vector3.new(31.6, 1.4, 15.3), Slope * CFrame.new(0, 0.9, 7.6))

        for _, Half: number in {0, math.pi} do
            local Corner: CFrame = CFrame.new(Side * 12, 14.6, 0) * CFrame.Angles(0, Half, 0) * CFrame.new(0, 0, -4.3)
            Add("Gable", Planks, Colors.Wood, Vector3.new(1, 7.3, 8.6), Corner).Shape = Enum.PartType.Wedge
        end
    end

    for _, X: number in {-8, 7.5} do
        Add("Window", Enum.Material.Neon, Colors.Glow, Vector3.new(4.4, 4.2, 0.3), CFrame.new(X, 6.2, 9.1))
        Add("Frame", Wood, Colors.DarkWood, Vector3.new(0.35, 4.4, 0.4), CFrame.new(X, 6.2, 9.2))
        Add("Frame", Wood, Colors.DarkWood, Vector3.new(4.6, 0.35, 0.4), CFrame.new(X, 6.2, 9.2))
        Add("Sill", Snow, Colors.Snow, Vector3.new(5, 0.5, 1), CFrame.new(X, 4, 9.4))
    end
    Add("Window", Enum.Material.Neon, Colors.Glow, Vector3.new(0.3, 3.4, 3.4), CFrame.new(-13.2, 6.4, 1))
    Add("Window", Enum.Material.Neon, Colors.Glow, Vector3.new(0.3, 2.4, 2.4), CFrame.new(-12.6, 13.6, 0))
    Add("Door", Wood, Color3.fromRGB(110, 44, 36), Vector3.new(4, 7, 0.4), CFrame.new(-0.3, 4.6, 9.2))

    local Awning: CFrame = CFrame.new(-0.3, 9.6, 12.2) * CFrame.Angles(math.rad(14), 0, 0)
    Add("Porch", Planks, Colors.Wood, Vector3.new(12, 0.6, 6), CFrame.new(-0.3, 0.9, 12))
    Add("PorchRoof", Planks, Colors.DarkWood, Vector3.new(13, 0.4, 7), Awning)
    Add("PorchSnow", Snow, Colors.Snow, Vector3.new(13.4, 0.9, 7.2), Awning * CFrame.new(0, 0.6, 0))
    for _, X: number in {-5.6, 5} do
        Add("Post", Wood, Colors.DarkWood, Vector3.new(0.6, 8, 0.6), CFrame.new(X, 4.9, 14.6))
    end

    local Brick: Enum.Material = Enum.Material.Cobblestone
    local Chimney: Part = Add("Chimney", Brick, Colors.Stone, Vector3.new(3.4, 12, 3.4), CFrame.new(7, 18.5, -3.5))
    Add("ChimneyTop", Stone, Colors.Stone, Vector3.new(4.2, 0.8, 4.2), CFrame.new(7, 24.6, -3.5))
    Outside.AddMound(Folder, Vector3.new(4, 0.8, 4), Base * CFrame.new(7, 24.9, -3.5))

    local Smoke: Attachment = Instance.new("Attachment")
    Smoke.Name = "SmokePoint"
    Smoke.Position = Vector3.new(0, 7.2, 0)
    Smoke.Parent = Chimney

    local Lamp: Part =
        Add("Glow", Enum.Material.Neon, Colors.Glow, Vector3.new(0.6, 0.9, 0.6), CFrame.new(3, 7.4, 13.6))
    Add("Hook", Wood, Colors.DarkWood, Vector3.new(0.2, 1.6, 0.2), CFrame.new(3, 8.6, 13.6))
    local Light: PointLight = Instance.new("PointLight")
    Light.Color = Colors.Light
    Light.Brightness = 2
    Light.Range = 40
    Light.Parent = Lamp

    for X = -15, 15, 7.5 do
        local Back: CFrame = CFrame.new(X, -1.6, -10 + Generator:NextNumber(-1, 1))
        Outside.AddMound(Folder, Vector3.new(11, 3.5, 8), Base * Back)
        if math.abs(X) > 5 then
            Outside.AddMound(Folder, Vector3.new(10, 2.6, 6), Base * CFrame.new(X, -1.6, 10.5))
        end
    end
    Outside.Finish(Folder)

    return `{#Folder:GetDescendants()} instances`
end