type Opening = {number}

local Thick: number = 0.8
local Deep: number, Wide: number = 17, 25
local Bottom: number, Top: number = 1, 11.9
local Floor: number = 1.3
local DoorHole: Opening = {-2.3, 1.7, 1, 8.3}
local FrontHoles: {Opening} = {{-10.2, -5.8, 4.1, 8.3}, DoorHole, {5.3, 9.7, 4.1, 8.3}}
local SideHoles: {Opening} = {{-0.7, 2.7, 4.7, 8.1}}

return function(Outside: any): string
    local Generator: Random = Random.new(Outside.Seed + 3)
    local Folder: Folder = Outside.Reset("SecondCabin")
    local Base: CFrame = CFrame.new(Outside.House) * CFrame.Angles(0, math.rad(-14), 0)
    local Colors: {[string]: Color3} = Outside.Colors
    local Planks: Enum.Material, Wood: Enum.Material = Enum.Material.WoodPlanks, Enum.Material.Wood
    local Stone: Enum.Material, Snow: Enum.Material = Enum.Material.Slate, Enum.Material.Snow
    local Warm: Color3 = Color3.fromRGB(128, 92, 66)

    local Bounds: Folder, Old: Instance? = Instance.new("Folder"), workspace.Bounds:FindFirstChild("Cottage")
    Bounds.Name = "Cottage"
    if Old then
        Old:Destroy()
    end

    local function Add(Name: string, Material: Enum.Material, Color: Color3, Size: Vector3, Position: CFrame): Part
        return Outside.Add(Folder, Name, Material, Color, Size, Base * Position)
    end

    -- The camera stops only at visible parts with collision
    local function Harden(Part: Part): ()
        Part.CanCollide = true
        Part.CanQuery = true
    end

    local function Block(Size: Vector3, Position: CFrame): Part
        local Part: Part = Outside.Add(Bounds, "Solid", Wood, Color3.new(1, 1, 1), Size, Base * Position)
        Part.Transparency = 1
        Part.CanCollide = true

        return Part
    end

    -- A wall along X of its frame, with holes for windows and doors
    local function AddWall(Frame: CFrame, Long: number, Holes: {Opening}): ()
        local function AddPiece(Low: number, High: number, Under: number, Over: number): ()
            if High - Low < 0.05 or Over - Under < 0.05 then
                return
            end

            local Place: CFrame = Frame * CFrame.new((Low + High) / 2, (Under + Over) / 2, 0)
            local Size: Vector3 = Vector3.new(High - Low, Over - Under, Thick)
            Harden(Add("Wall", Planks, Warm, Size, Place))
        end

        local Cursor: number = -Long / 2
        for _, v: Opening in Holes do
            AddPiece(Cursor, v[1], Bottom, Top)
            AddPiece(v[1], v[2], Bottom, v[3])
            AddPiece(v[1], v[2], v[4], Top)
            Cursor = v[2]
        end

        AddPiece(Cursor, Long / 2, Bottom, Top)
        for Level = 0, 4 do
            local Y: number, Start: number = 2 + Level * 2.1, -Long / 2 - 1.2
            local Rest: {Opening} = table.clone(Holes)
            table.insert(Rest, {Long / 2 + 1.2, 0, -100, 100})
            for _, v: Opening in Rest do
                if Y + 0.5 < v[3] or Y - 0.5 > v[4] then
                    continue
                end

                if v[1] - Start > 0.3 then
                    local Middle: CFrame = Frame * CFrame.new((Start + v[1]) / 2, Y, 0.35)
                    Outside.AddPole(Folder, "Log", Colors.DarkWood, v[1] - Start, 1.1, Base * Middle)
                end

                Start = v[2]
            end
        end
    end

    -- A window: glass, a frame, and a bright pane that only shows from far away
    local function AddWindow(Frame: CFrame, Hole: Opening): ()
        local X: number, Y: number = (Hole[1] + Hole[2]) / 2, (Hole[3] + Hole[4]) / 2
        local Width: number, Height: number = Hole[2] - Hole[1], Hole[4] - Hole[3]
        local Place: CFrame = Frame * CFrame.new(X, Y, 0)
        local Glass: Part = Add("Glass", Enum.Material.Glass, Color3.fromRGB(190, 212, 235), Vector3.new(Width, Height, 0.08), Place)
        Glass.Transparency = 0.75
        Add("Pane", Enum.Material.Neon, Colors.Glow, Vector3.new(Width, Height, 0.1), Place * CFrame.new(0, 0, 0.12))
        Block(Vector3.new(Width, Height, Thick), Place)
        for _, Side: number in {-1, 1} do
            Add("Frame", Wood, Colors.DarkWood, Vector3.new(0.4, Height + 0.8, 1.7), Place * CFrame.new(Side * (Width / 2 + 0.1), 0, 0.25))
            Add("Frame", Wood, Colors.DarkWood, Vector3.new(Width + 0.6, 0.4, 1.7), Place * CFrame.new(0, Side * (Height / 2 + 0.1), 0.25))
        end

        Add("Frame", Wood, Colors.DarkWood, Vector3.new(0.24, Height, 0.4), Place)
        Add("Frame", Wood, Colors.DarkWood, Vector3.new(Width, 0.24, 0.4), Place)
        Add("Sill", Snow, Colors.Snow, Vector3.new(Width + 0.7, 0.4, 0.9), Place * CFrame.new(0, 0.45 - Height / 2, 0.75))
    end

    Harden(Add("Base", Stone, Colors.Stone, Vector3.new(27, 4, 19), CFrame.new(0, -0.8, 0)))
    Add("Floor", Planks, Color3.fromRGB(118, 82, 56), Vector3.new(Wide - 1, 0.1, Deep - 1), CFrame.new(0, Floor - 0.05, 0))
    Block(Vector3.new(27, 4.1, 19), CFrame.new(0, Floor - 2.05, 0))

    local Front: CFrame, Back: CFrame = CFrame.new(0, 0, Deep / 2 - Thick / 2), CFrame.new(0, 0, Thick / 2 - Deep / 2) * CFrame.Angles(0, math.pi, 0)
    local Left: CFrame = CFrame.new(Thick / 2 - Wide / 2, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0)
    local Right: CFrame = CFrame.new(Wide / 2 - Thick / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
    AddWall(Front, Wide, FrontHoles)
    AddWall(Back, Wide, {})
    AddWall(Left, Deep, SideHoles)
    AddWall(Right, Deep, {})
    AddWindow(Front, FrontHoles[1])
    AddWindow(Front, FrontHoles[3])
    AddWindow(Left, SideHoles[1])
    Add("Window", Enum.Material.Neon, Colors.Glow, Vector3.new(0.3, 2.4, 2.4), CFrame.new(-12.6, 13.8, 0))

    for _, Side: number in {-1, 1} do
        local Facing: CFrame = CFrame.Angles(0, math.pi / 2 + math.pi / 2 * Side, 0)
        local Slope: CFrame = CFrame.new(0, 19, 0) * Facing * CFrame.Angles(math.rad(40), 0, 0)
        Harden(Add("Roof", Planks, Colors.DarkWood, Vector3.new(31, 0.6, 15), Slope * CFrame.new(0, 0, 7.5)))
        Add("RoofSnow", Snow, Colors.Snow, Vector3.new(31.6, 1.4, 15.3), Slope * CFrame.new(0, 0.9, 7.6))
        Block(Vector3.new(31, 2, 15), Slope * CFrame.new(0, 0.8, 7.5))

        for _, Half: number in {0, math.pi} do
            local Corner: CFrame = CFrame.new(Side * 12, 15.4, 0) * CFrame.Angles(0, Half, 0) * CFrame.new(0, 0, -4.3)
            local Gable: Part = Add("Gable", Planks, Warm, Vector3.new(1, 7.1, 8.6), Corner)
            Gable.Shape = Enum.PartType.Wedge
            Harden(Gable)
        end
    end

    -- The door swings out, like the one of the big cabin
    local Leaf: Model, Hinge: CFrame = Outside.Group(Folder, "Leaf"), CFrame.new(DoorHole[1], Floor, Deep / 2 - 0.3)
    local Red: Color3 = Color3.fromRGB(122, 44, 36)
    for Index = 0, 4 do
        Outside.Add(Leaf, "Board", Wood, Red:Lerp(Color3.new(), Index % 2 * 0.12), Vector3.new(0.78, 6.95, 0.3), Base * Hinge * CFrame.new(0.4 + Index * 0.8, 3.5, 0))
    end
    for _, Z: number in {-0.22, 0.22} do
        for _, Y: number in {1, 5.9} do
            Outside.Add(Leaf, "Rail", Wood, Colors.DarkWood, Vector3.new(3.8, 0.5, 0.16), Base * Hinge * CFrame.new(2, Y, Z))
        end
        Outside.Add(Leaf, "Brace", Wood, Colors.DarkWood, Vector3.new(0.4, 5.6, 0.12), Base * Hinge * CFrame.new(2, 3.45, Z) * CFrame.Angles(0, 0, math.rad(-36)))
        local Knob: Part = Outside.Add(Leaf, "Knob", Enum.Material.Metal, Color3.fromRGB(196, 152, 84), Vector3.new(0.4, 0.4, 0.4), Base * Hinge * CFrame.new(3.55, 3.4, Z * 1.9))
        Knob.Shape = Enum.PartType.Ball
    end
    Leaf:SetAttribute("Door", "Cottage")
    Leaf:SetAttribute("Hinge", Base * Hinge)
    Leaf:SetAttribute("Swing", math.rad(-105))
    Leaf:AddTag("DoorLeaf")

    local Blocker: Part = Block(Vector3.new(4, 7.2, 0.8), CFrame.new(-0.3, Floor + 3.5, Deep / 2 - 0.4))
    Blocker.Name = "Blocker"
    Blocker:SetAttribute("Door", "Cottage")
    Blocker:AddTag("Door")
    for _, X: number in {DoorHole[1] - 0.2, DoorHole[2] + 0.2} do
        Add("Frame", Wood, Colors.DarkWood, Vector3.new(0.5, 7.6, 1.8), CFrame.new(X, 4.8, Deep / 2 - 0.2))
    end
    Add("Frame", Wood, Colors.DarkWood, Vector3.new(4.9, 0.5, 1.8), CFrame.new(-0.3, 8.5, Deep / 2 - 0.2))

    local Awning: CFrame = CFrame.new(-0.3, 9.9, 12.2) * CFrame.Angles(math.rad(14), 0, 0)
    Add("Porch", Planks, Colors.Wood, Vector3.new(12, 0.6, 6.6), CFrame.new(-0.3, 0.95, 12))
    Add("Step", Planks, Colors.Wood, Vector3.new(6, 0.5, 1.6), CFrame.new(-0.3, 0.4, 16))
    Block(Vector3.new(12, 2, 6.6), CFrame.new(-0.3, 0.25, 12))
    Block(Vector3.new(6, 1.6, 1.8), CFrame.new(-0.3, -0.15, 16))
    Add("PorchRoof", Planks, Colors.DarkWood, Vector3.new(13, 0.4, 7), Awning)
    Add("PorchSnow", Snow, Colors.Snow, Vector3.new(13.4, 0.9, 7.2), Awning * CFrame.new(0, 0.6, 0))
    for _, X: number in {-5.6, 5} do
        Add("Post", Wood, Colors.DarkWood, Vector3.new(0.6, 8.2, 0.6), CFrame.new(X, 5, 14.6))
        Block(Vector3.new(0.7, 8.2, 0.7), CFrame.new(X, 5, 14.6))
    end

    local Brick: Enum.Material = Enum.Material.Cobblestone
    local Chimney: Part = Add("Chimney", Brick, Colors.Stone, Vector3.new(3.4, 9, 3.4), CFrame.new(7, 20, -5))
    Add("ChimneyTop", Stone, Colors.Stone, Vector3.new(4.2, 0.8, 4.2), CFrame.new(7, 24.6, -5))
    Outside.AddMound(Folder, Vector3.new(4, 0.8, 4), Base * CFrame.new(7, 24.9, -5))

    local Smoke: Attachment = Instance.new("Attachment")
    Smoke.Name = "SmokePoint"
    Smoke.Position = Vector3.new(0, 5.7, 0)
    Smoke.Parent = Chimney

    local Lamp: Part =
        Add("Glow", Enum.Material.Neon, Colors.Glow, Vector3.new(0.6, 0.9, 0.6), CFrame.new(3, 7.6, 13.6))
    Add("Hook", Wood, Colors.DarkWood, Vector3.new(0.2, 1.6, 0.2), CFrame.new(3, 8.8, 13.6))
    local Light: PointLight = Instance.new("PointLight")
    Light.Color = Colors.Light
    Light.Brightness = 2
    Light.Range = 40
    Light.Parent = Lamp

    for X = -15, 15, 7.5 do
        local Behind: CFrame = CFrame.new(X, -1.6, -13 + Generator:NextNumber(-0.6, 0.6))
        Outside.AddMound(Folder, Vector3.new(11, 3.5, 8), Base * Behind)
        if math.abs(X) > 5 then
            Outside.AddMound(Folder, Vector3.new(10, 2.6, 6), Base * CFrame.new(X, -1.6, 11.6))
        end
    end

    Folder:SetAttribute("Center", (Base * CFrame.new(0, Floor, 0)).Position)
    Outside.Finish(Folder)
    Bounds.Parent = workspace.Bounds

    return `{#Folder:GetDescendants()} instances, {#Bounds:GetChildren()} solids`
end
