local AssetService: AssetService = game:GetService("AssetService")
local Workspace: Workspace = game:GetService("Workspace")

local Solids: any = ...
local MoundHeight: number = 1.5
local Upright: CFrame = Solids.Upright
local Templates: {[string]: BasePart} = {}
local Params: RaycastParams = RaycastParams.new()
Params.FilterType = Enum.RaycastFilterType.Include
Params.FilterDescendantsInstances = {Workspace.Terrain}

local Outside: {[string]: any} = {
    Seed = 2612,
    Terrain = Workspace.Terrain,
    Lake = Vector3.new(10, -1, -180),
    LakeRadius = 95,
    House = Vector3.new(70, 6, -300),
    Upright = Upright,
    Turn = Solids.Turn,
    Path = {
        Vector3.new(-26, 0, -40),
        Vector3.new(-27, 0, -52),
        Vector3.new(-25, 0, -63),
        Vector3.new(-16, 0, -71),
        Vector3.new(-4, 0, -76),
        Vector3.new(4, 0, -84),
        Vector3.new(7, 0, -96)
    },
    Colors = {
        Wood = Color3.fromRGB(98, 72, 54),
        DarkWood = Color3.fromRGB(66, 48, 38),
        CutWood = Color3.fromRGB(206, 164, 116),
        Snow = Color3.fromRGB(226, 234, 248),
        Print = Color3.fromRGB(122, 138, 176),
        Iron = Color3.fromRGB(38, 40, 46),
        Stone = Color3.fromRGB(96, 98, 108),
        Glow = Color3.fromRGB(255, 112, 40),
        Light = Color3.fromRGB(255, 158, 74)
    },
    Meshes = {
        PineB = {"rbxassetid://94351691728102", "rbxassetid://75292677549717"},
        PineC = {"rbxassetid://88128599633745", "rbxassetid://116950718168546"},
        PineD = {"rbxassetid://101483147240707", "rbxassetid://139206499412749"},
        PineE = {"rbxassetid://98575775298969", "rbxassetid://130649640309688"},
        PineF = {"rbxassetid://114873522794557", "rbxassetid://106319252551225"},
        Grove = {"rbxassetid://128944997196533", "rbxassetid://92018398025122"},
        Deer = {"rbxassetid://94723303877749", "rbxassetid://131804956908479"},
        Doe = {"rbxassetid://86689503256338", "rbxassetid://70854418522458"},
        Log = {"rbxassetid://130056190335490", "rbxassetid://112698913595445"},
        Rock = {"rbxassetid://115233851525735", "rbxassetid://78512234724837"},
        Snowman = {"rbxassetid://110029194047094", "rbxassetid://108177042133740"},
        Sled = {"rbxassetid://109310104901619", "rbxassetid://100182606247618"},
        Stump = {"rbxassetid://97064575225461", "rbxassetid://100548401715510"}
    }
}

function Outside.GetPathDistance(X: number, Z: number): number
    local Best: number = math.huge
    if X < -60 or X > 40 or Z < -130 or Z > -10 then
        return Best
    end

    local Point: Vector3 = Vector3.new(X, 0, Z)
    for Index = 1, #Outside.Path - 1 do
        local Start: Vector3 = Outside.Path[Index]
        local Line: Vector3 = Outside.Path[Index + 1] - Start
        local Alpha: number = math.clamp((Point - Start):Dot(Line) / Line:Dot(Line), 0, 1)
        Best = math.min(Best, (Point - Start - Line * Alpha).Magnitude)
    end

    return Best
end

function Outside.GetShore(X: number, Z: number): number
    local Distance: number = math.sqrt((X - Outside.Lake.X) ^ 2 + (Z - Outside.Lake.Z) ^ 2)

    return Distance - Outside.LakeRadius - math.noise(X / 38, Z / 38, 2.2) * 16
end

function Outside.GetHouseDistance(X: number, Z: number): number
    return math.sqrt((X - Outside.House.X) ^ 2 + (Z - Outside.House.Z) ^ 2)
end

function Outside.GetGround(X: number, Z: number): (Vector3, Vector3)
    local Hit: RaycastResult? = Workspace:Raycast(Vector3.new(X, 500, Z), Vector3.new(0, -540, 0), Params)
    if not Hit then
        return Vector3.new(X, 0, Z), Vector3.yAxis
    end

    return Hit.Position, Hit.Normal
end

function Outside.Stand(X: number, Z: number, Yaw: number, Sink: number, Tilt: number?): CFrame
    local Position: Vector3, Normal: Vector3 = Outside.GetGround(X, Z)
    local Up: Vector3 = Vector3.yAxis:Lerp(Normal, Tilt or 0).Unit
    local Side: Vector3 = Up:Cross(Vector3.new(math.sin(Yaw), 0, math.cos(Yaw))).Unit

    return CFrame.fromMatrix(Position - Up * Sink, Side, Up)
end

function Outside.Reset(Name: string): Folder
    local Parent: Instance = Workspace:FindFirstChild("Outside") or Instance.new("Folder")
    Parent.Name = "Outside"
    Parent.Parent = Workspace

    local Old: Instance? = Parent:FindFirstChild(Name)
    if Old then
        Old:Destroy()
    end

    local Folder: Folder = Instance.new("Folder")
    Folder.Name = Name

    return Folder
end

function Outside.Finish(Folder: Folder): ()
    Folder.Parent = Workspace.Outside
    Solids.Smooth(Folder)
end

function Outside.Group(Parent: Instance, Name: string): Model
    local Model: Model = Instance.new("Model")
    Model.Name = Name
    Model.Parent = Parent

    return Model
end

function Outside.Prepare(Part: BasePart): ()
    Part.Anchored = true
    Part.CanCollide = false
    Part.CanTouch = false
    Part.CanQuery = false
    Part.CastShadow = false
end

function Outside.Add(
    Parent: Instance,
    Name: string,
    Material: Enum.Material,
    Color: Color3,
    Size: Vector3,
    Position: CFrame
): Part
    local Part: Part = Instance.new("Part")
    Outside.Prepare(Part)
    Part.Name = Name
    Part.TopSurface = Enum.SurfaceType.Smooth
    Part.BottomSurface = Enum.SurfaceType.Smooth
    Part.Material = Material
    Part.Color = Color
    Part.Size = Size
    Part.CFrame = Position
    Part.Parent = Parent

    return Part
end

function Outside.AddPole(
    Parent: Instance,
    Name: string,
    Color: Color3,
    Length: number,
    Width: number,
    Position: CFrame
): Part
    local Pole: Part = Outside.Add(Parent, Name, Enum.Material.Wood, Color, Vector3.new(Length, Width, Width), Position)
    Pole.Shape = Enum.PartType.Cylinder

    return Pole
end

function Outside.Join(Parts: {BasePart}, Kind: string?): PartOperation
    local Result: PartOperation = Solids.Combine(Parts, Kind)
    Outside.Prepare(Result)
    Result.Material = Enum.Material.Snow

    return Result
end

function Outside.Place(Parent: Instance, Name: string, Height: number, Width: number, Position: CFrame): MeshPart
    if not Templates[Name] then
        local Part: MeshPart = AssetService:CreateMeshPartAsync(Content.fromUri(Outside.Meshes[Name][1]), {
            CollisionFidelity = Enum.CollisionFidelity.Box,
            RenderFidelity = Enum.RenderFidelity.Automatic
        })
        Outside.Prepare(Part)
        Part.Name = Name
        Part.TextureID = Outside.Meshes[Name][2]
        Part.Material = Enum.Material.SmoothPlastic
        Templates[Name] = Part
    end

    local Copy: MeshPart = Templates[Name]:Clone()
    local Scale: number = Height / Copy.Size.Y
    Copy.Size *= Vector3.new(Scale * Width, Scale, Scale * Width)
    Copy.CFrame = Position * CFrame.new(0, Height / 2, 0)
    Copy.Parent = Parent

    return Copy
end

function Outside.AddMound(Parent: Instance, Size: Vector3, Position: CFrame): ()
    if not Templates.Mound then
        local Dome: PartOperation = Solids.Turn({{8, 0}, {7.2, 1.7}, {5.2, 3.1}, {2.6, 3.8}, {0.1, 4}}, 14)
        Outside.Prepare(Dome)
        Dome.Name = "Mound"
        Dome.Material = Enum.Material.Snow
        Dome.UsePartColor = true
        Dome.Color = Outside.Colors.Snow
        Templates.Mound = Dome
    end

    local Mound: BasePart = Templates.Mound:Clone()
    Mound.Size = Size * Vector3.new(1, MoundHeight, 1)
    Mound.CFrame = Position * CFrame.new(0, Mound.Size.Y / 2, 0)
    Mound.Parent = Parent
end

function Outside.AddLantern(Parent: Instance, Base: CFrame): ()
    local Colors: {[string]: Color3} = Outside.Colors
    local Metal: Enum.Material = Enum.Material.Metal
    local Lamp: CFrame = Base * CFrame.new(1.6, 4.9, 0)
    local Model: Model = Outside.Group(Parent, "Lantern")
    Outside.AddPole(Model, "Post", Colors.DarkWood, 7.4, 0.5, Base * CFrame.new(0, 2.9, 0) * Upright)

    local Arm: CFrame = Base * CFrame.new(0.85, 6.1, 0)
    local Brace: CFrame = Base * CFrame.new(0.55, 5.55, 0) * CFrame.Angles(0, 0, math.rad(42))
    Outside.Add(Model, "Arm", Enum.Material.Wood, Colors.DarkWood, Vector3.new(2.1, 0.32, 0.32), Arm)
    Outside.Add(Model, "Brace", Enum.Material.Wood, Colors.DarkWood, Vector3.new(1.3, 0.2, 0.2), Brace)
    Outside.Add(Model, "Hook", Metal, Colors.Iron, Vector3.new(0.1, 0.5, 0.1), Lamp * CFrame.new(0, 0.85, 0))
    Outside.Add(Model, "Roof", Metal, Colors.Iron, Vector3.new(0.95, 0.18, 0.95), Lamp * CFrame.new(0, 0.55, 0))
    Outside.Add(Model, "Bottom", Metal, Colors.Iron, Vector3.new(0.85, 0.14, 0.85), Lamp * CFrame.new(0, -0.55, 0))
    for _, X: number in {-0.34, 0.34} do
        for _, Z: number in {-0.34, 0.34} do
            Outside.Add(Model, "Bar", Metal, Colors.Iron, Vector3.new(0.08, 1, 0.08), Lamp * CFrame.new(X, 0, Z))
        end
    end

    local Glow: Part = Outside.Add(Model, "Glow", Enum.Material.Neon, Colors.Glow, Vector3.new(0.5, 0.8, 0.5), Lamp)
    local Light: PointLight = Instance.new("PointLight")
    Light.Color = Colors.Light
    Light.Brightness = 1.8
    Light.Range = 23
    Light.Parent = Glow

    Outside.AddMound(Model, Vector3.new(1.15, 0.35, 1.15), Lamp * CFrame.new(0, 0.6, 0))
    Outside.AddMound(Model, Vector3.new(0.8, 0.45, 0.8), Base * CFrame.new(-0.05, 6.5, 0))
    Outside.AddMound(Model, Vector3.new(2.4, 0.6, 2.2), Base * CFrame.new(0, -0.1, 0))
end

return Outside