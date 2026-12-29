local AssetService: AssetService = game:GetService("AssetService")
local Workspace: Workspace = game:GetService("Workspace")

local Solids: any = ...

type Look = {
    Color: Color3,
    Material: Enum.Material,
    Vary: number?,
    Transparency: number?,
    Reflectance: number?,
    Shadow: boolean?
}

local Cabin: {[string]: any} = {
    Slope = math.atan(20 / 28),
    Ridge = 42,
    Random = Random.new(2612),
    Join = Solids.Combine,
    Stones = {"StoneA", "StoneB", "StoneB", "StoneD"},
    StoneTints = {
        Color3.fromRGB(96, 98, 104),
        Color3.fromRGB(138, 122, 102),
        Color3.fromRGB(112, 92, 80),
        Color3.fromRGB(150, 146, 140)
    },
    Meshes = {
        Log = "rbxassetid://105062666471111",
        Icicles = "rbxassetid://93834525667601",
        Ring = "rbxassetid://106825323631533",
        BranchA = "rbxassetid://76069964067456",
        BranchB = "rbxassetid://125554760688402",
        StoneA = "rbxassetid://83250181347026",
        StoneB = "rbxassetid://108225779218559",
        StoneC = "rbxassetid://115263333248549",
        StoneD = "rbxassetid://88286216923055"
    }
}

local Looks: {[string]: Look} = {
    Log = {Color = Color3.fromRGB(121, 94, 70), Material = Enum.Material.Wood, Vary = 0.11},
    Pine = {Color = Color3.fromRGB(150, 122, 94), Material = Enum.Material.Wood, Vary = 0.1},
    Ceiling = {Color = Color3.fromRGB(82, 64, 50), Material = Enum.Material.Wood, Vary = 0.12},
    Board = {Color = Color3.fromRGB(116, 82, 57), Material = Enum.Material.Wood, Vary = 0.14},
    Timber = {Color = Color3.fromRGB(92, 65, 46), Material = Enum.Material.Wood, Vary = 0.05},
    Trim = {Color = Color3.fromRGB(78, 54, 38), Material = Enum.Material.Wood, Vary = 0.04},
    Gap = {Color = Color3.fromRGB(38, 27, 20), Material = Enum.Material.Wood},
    Chink = {Color = Color3.fromRGB(150, 133, 110), Material = Enum.Material.Plaster},
    Stone = {Color = Color3.fromRGB(122, 115, 107), Material = Enum.Material.Slate, Vary = 0.16},
    Slab = {Color = Color3.fromRGB(104, 100, 97), Material = Enum.Material.Slate, Vary = 0.08},
    Mortar = {Color = Color3.fromRGB(70, 64, 59), Material = Enum.Material.Concrete},
    Brick = {Color = Color3.fromRGB(52, 37, 32), Material = Enum.Material.Brick},
    Nail = {Color = Color3.fromRGB(74, 54, 40), Material = Enum.Material.Metal, Shadow = false},
    Door = {Color = Color3.fromRGB(116, 34, 30), Material = Enum.Material.Wood},
    Glow = {Color = Color3.fromRGB(255, 130, 50), Material = Enum.Material.Neon, Shadow = false},
    Brass = {Color = Color3.fromRGB(196, 152, 84), Material = Enum.Material.Metal, Reflectance = 0.1},
    Iron = {Color = Color3.fromRGB(44, 43, 46), Material = Enum.Material.Metal},
    Snow = {Color = Color3.fromRGB(232, 239, 250), Material = Enum.Material.Snow},
    Ice = {
        Color = Color3.fromRGB(202, 226, 244),
        Material = Enum.Material.SmoothPlastic,
        Transparency = 0.3,
        Reflectance = 0.15,
        Shadow = false
    },
    Glass = {
        Color = Color3.fromRGB(190, 212, 235),
        Material = Enum.Material.SmoothPlastic,
        Transparency = 0.9,
        Reflectance = 0.5,
        Shadow = false
    },
    Hidden = {Color = Color3.new(1, 1, 1), Material = Enum.Material.SmoothPlastic, Transparency = 1, Shadow = false}
}

local Templates: {[string]: BasePart} = {}

local function Dress(Object: BasePart, Name: string): BasePart
    local Style: Look = Looks[Name]
    local Vary: number = Style.Vary or 0
    local Light: number = 1 + Cabin.Random:NextNumber(-Vary, Vary)
    local Warm: number = Cabin.Random:NextNumber(-Vary, Vary) * 0.25

    Object.Name = Name
    Object.Anchored = true
    Object.CanCollide = false
    Object.CanTouch = false
    Object.CanQuery = false
    Object.CastShadow = Style.Shadow ~= false
    Object.Color = Color3.new(
        math.min(Style.Color.R * (Light + Warm), 1),
        math.min(Style.Color.G * Light, 1),
        math.min(Style.Color.B * (Light - Warm), 1)
    )
    Object.Material = Style.Material
    Object.Transparency = Style.Transparency or 0
    Object.Reflectance = Style.Reflectance or 0

    return Object
end

local function Place(Parent: Instance, Object: BasePart, Look: string, Size: Vector3, Pivot: CFrame): BasePart
    Dress(Object, Look)
    Object.Size = Size
    Object.CFrame = Pivot

    if Size.X + Size.Y + Size.Z - math.max(Size.X, Size.Y, Size.Z) < 0.95 then
        Object.CastShadow = false
    end

    if Object:IsA("PartOperation") then
        Object.UsePartColor = true
    end

    Object.Parent = Parent

    return Object
end

local function Aim(From: Vector3, To: Vector3, Up: Vector3?): CFrame
    local Line: Vector3 = (To - From).Unit

    return CFrame.lookAt((From + To) / 2, To, Up or (math.abs(Line.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis))
end

function Cabin.Start(Name: string): Folder
    Cabin.Random = Random.new(2612)

    local Folder: Folder = Instance.new("Folder")
    Folder.Name = Name

    return Folder
end

function Cabin.Finish(Folder: Folder, Root: string?): string
    local Home: Instance = Workspace:FindFirstChild(Root or "Cabin") or Instance.new("Folder")
    Home.Name = Root or "Cabin"
    Home.Parent = Workspace

    local Old: Instance? = Home:FindFirstChild(Folder.Name)
    if Old then
        Old:ClearAllChildren()
        Old.Parent = nil
    end

    Folder.Parent = Home

    return `{#Folder:GetDescendants()} objects`
end

function Cabin.Part(Parent: Instance, Look: string, Size: Vector3, Pivot: CFrame): Part
    local Object: Part = Instance.new("Part")
    Object.TopSurface = Enum.SurfaceType.Smooth
    Object.BottomSurface = Enum.SurfaceType.Smooth

    return Place(Parent, Object, Look, Size, Pivot) :: Part
end

function Cabin.Box(Parent: Instance, Look: string, Min: Vector3, Max: Vector3): Part
    return Cabin.Part(Parent, Look, Max - Min, CFrame.new((Min + Max) / 2))
end

function Cabin.Solid(Object: BasePart): BasePart
    Object.CanCollide = true
    Object.CanQuery = true

    return Object
end

function Cabin.Rod(Parent: Instance, Look: string, From: Vector3, To: Vector3, Width: number): Part
    local Object: Part = Cabin.Part(
        Parent,
        Look,
        Vector3.new((To - From).Magnitude, Width, Width),
        Aim(From, To) * CFrame.Angles(0, math.pi / 2, 0)
    )
    Object.Shape = Enum.PartType.Cylinder

    return Object
end

function Cabin.Mesh(Parent: Instance, Look: string, Key: string, Size: Vector3, Pivot: CFrame): BasePart
    if not Templates[Key] then
        Templates[Key] = AssetService:CreateMeshPartAsync(Content.fromUri(Cabin.Meshes[Key]), {
            CollisionFidelity = Enum.CollisionFidelity.Box,
            RenderFidelity = Enum.RenderFidelity.Automatic
        })
    end

    local Object: BasePart = Place(Parent, Templates[Key]:Clone(), Look, Size, Pivot)
    Object.CastShadow = false

    return Object
end

function Cabin.Log(Parent: Instance, Look: string, From: Vector3, To: Vector3, Width: number): BasePart
    return Cabin.Mesh(
        Parent,
        Look,
        "Log",
        Vector3.new(Width, Width, (To - From).Magnitude + 0.3),
        Aim(From, To) * CFrame.Angles(0, 0, Cabin.Random:NextInteger(0, 7) * math.pi / 4)
    )
end

function Cabin.Branch(Parent: Instance, Foot: Vector3, Height: number, Along: Vector3): ()
    local Rng: Random = Cabin.Random
    local Forked: boolean = Rng:NextNumber() < 0.4
    local Lean: CFrame = CFrame.Angles(0, Rng:NextInteger(0, 1) * math.pi, Rng:NextNumber(-0.16, 0.16))
    local Size: Vector3 = Forked and Vector3.new(1.25, Height + 0.3, 0.34) or Vector3.new(0.62, Height + 0.3, 0.6)
    local Frame: CFrame = CFrame.fromMatrix(Foot + Vector3.new(0, Height / 2, 0), Along, Vector3.yAxis)

    Cabin.Mesh(Parent, "Pine", Forked and "BranchB" or "BranchA", Size, Frame * Lean)
end

function Cabin.Shape(Key: string, Build: (Folder: Folder) -> BasePart): BasePart
    if not Templates[Key] then
        Templates[Key] = Build(Instance.new("Folder"))
    end

    return Templates[Key]
end

function Cabin.Stamp(Parent: Instance, Look: string, Source: BasePart, Pivot: CFrame): BasePart
    return Place(Parent, Source:Clone(), Look, Source.Size, Pivot * Source.CFrame)
end

function Cabin.Timber(
    Parent: Instance,
    Look: string,
    From: Vector3,
    To: Vector3,
    Width: number,
    Height: number,
    Up: Vector3?
): BasePart
    local Step: number = math.round(math.log(Width / Height, 2))
    local Wide: number = 2 ^ Step
    local Source: BasePart = Cabin.Shape(`Timber {Step}`, function(Folder: Folder)
        local Edge: number = (Wide + 1 - math.min(Wide, 1) * 0.26) / math.sqrt(2)

        return Solids.Combine({
            Cabin.Part(Folder, "Timber", Vector3.new(Wide, 1, 4), CFrame.identity),
            Cabin.Part(Folder, "Timber", Vector3.new(Edge, Edge, 5), CFrame.Angles(0, 0, math.pi / 4))
        }, "Intersect")
    end)

    return Place(Parent, Source:Clone(), Look, Vector3.new(Width, Height, (To - From).Magnitude), Aim(From, To, Up))
end

function Cabin.Face(Origin: Vector3, Out: Vector3): CFrame
    return CFrame.fromMatrix(Origin, Vector3.yAxis:Cross(Out), Vector3.yAxis, Out)
end

function Cabin.StoneWall(
    Parent: Instance,
    Frame: CFrame,
    Width: number,
    Height: number,
    Cell: number,
    Blocked: ((X: number, Y: number) -> boolean)?
): ()
    local Rng: Random = Cabin.Random
    local Columns: number = math.round(Width / Cell)
    local Rows: number = math.round(Height / Cell)
    local Scale: Vector3 = Vector3.new(Width / Columns, Height / Rows, 1)
    local Used: {[number]: boolean} = {}

    local function IsFree(Column: number, Row: number, Wide: number, High: number): boolean
        for X: number = Column, Column + Wide - 1 do
            for Y: number = Row, Row + High - 1 do
                if X >= Columns or Y >= Rows or Used[Y * Columns + X] then
                    return false
                end
            end
        end

        return true
    end

    for Row: number = 0, Rows - 1 do
        for Column: number = 0, Columns - 1 do
            if Blocked and Blocked((Column + 0.5) * Scale.X, (Row + 0.5) * Scale.Y) then
                Used[Row * Columns + Column] = true
            end
        end
    end

    for Row: number = 0, Rows - 1 do
        for Column: number = 0, Columns - 1 do
            if Used[Row * Columns + Column] then
                continue
            end

            local Wide: number, High: number = Rng:NextInteger(3, 6), Rng:NextInteger(2, 4)

            while not IsFree(Column, Row, Wide, High) do
                if Wide > High or High == 1 then
                    Wide -= 1
                else
                    High -= 1
                end
            end

            for X: number = Column, Column + Wide - 1 do
                for Y: number = Row, Row + High - 1 do
                    Used[Y * Columns + X] = true
                end
            end

            local Size: Vector3 = Vector3.new(Wide * Scale.X + 0.1, High * Scale.Y + 0.1, Rng:NextNumber(1, 1.4))
            local Middle: Vector3 = Vector3.new((Column + Wide / 2) * Scale.X, (Row + High / 2) * Scale.Y, 0)
            local Turn: CFrame = CFrame.Angles(
                0,
                Rng:NextInteger(0, 1) * math.pi,
                Rng:NextInteger(0, 1) * math.pi + Rng:NextNumber(-0.05, 0.05)
            )
            local Stone: BasePart = Cabin.Mesh(
                Parent,
                "Stone",
                Cabin.Stones[Rng:NextInteger(1, #Cabin.Stones)],
                Size,
                Frame * CFrame.new(Middle) * Turn
            )
            Stone.Color = Stone.Color:Lerp(Cabin.StoneTints[Rng:NextInteger(1, #Cabin.StoneTints)], 0.45)
        end
    end
end

function Cabin.GetRoof(Side: number, X: number, Down: number, Lift: number): CFrame
    return CFrame.new(X, Cabin.Ridge, 0) * CFrame.Angles(Side * Cabin.Slope, 0, 0) * CFrame.new(0, Lift, Side * Down)
end

function Cabin.GetRoofHeight(Z: number): number
    return Cabin.Ridge - math.abs(Z) * 20 / 28
end

return Cabin