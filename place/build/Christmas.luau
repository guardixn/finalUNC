local AssetService: AssetService = game:GetService("AssetService")
local Workspace: Workspace = game:GetService("Workspace")

local Solids: any = ...

type Source = {
    Mesh: string,
    Texture: string?
}

type Look = {
    Color: Color3,
    Material: Enum.Material,
    Reflectance: number?
}

local Kit: {[string]: any} = {
    Solids = Solids,
    Seed = Random.new(24),
    Templates = {},
    TreeBase = Vector3.new(4, 4, -18),
    Colors = {
        Red = Color3.fromRGB(122, 24, 28),
        Green = Color3.fromRGB(30, 66, 44),
        Gold = Color3.fromRGB(206, 158, 74),
        Cream = Color3.fromRGB(196, 177, 145),
        Paper = Color3.fromRGB(164, 146, 116),
        Kraft = Color3.fromRGB(171, 128, 84),
        Birch = Color3.fromRGB(212, 176, 128),
        Dark = Color3.fromRGB(58, 38, 26),
        Warm = Color3.fromRGB(190, 122, 80),
        Candlelight = Color3.fromRGB(255, 178, 102),
        Snow = Color3.fromRGB(204, 212, 224)
    }
}

local Looks: {[string]: Look} = {
    Paint = {Color = Kit.Colors.Red, Material = Enum.Material.SmoothPlastic},
    Wood = {Color = Kit.Colors.Dark, Material = Enum.Material.Wood},
    Cloth = {Color = Kit.Colors.Red, Material = Enum.Material.Fabric},
    Satin = {Color = Kit.Colors.Red, Material = Enum.Material.SmoothPlastic, Reflectance = 0.06},
    Needle = {Color = Color3.fromRGB(30, 60, 40), Material = Enum.Material.SmoothPlastic},
    Metal = {Color = Kit.Colors.Gold, Material = Enum.Material.Metal, Reflectance = 0.12},
    Ball = {Color = Kit.Colors.Red, Material = Enum.Material.SmoothPlastic, Reflectance = 0.22},
    Glow = {Color = Kit.Colors.Warm, Material = Enum.Material.Neon},
    Snow = {Color = Kit.Colors.Snow, Material = Enum.Material.Snow}
}

local Meshes: {[string]: Source} = {
    Fan = {Mesh = "rbxassetid://107562610862113"},
    Tuft = {Mesh = "rbxassetid://107017107323869"},
    Sprig = {Mesh = "rbxassetid://103582628482699"},
    Stocking = {Mesh = "rbxassetid://70773497143581", Texture = "rbxassetid://113147614401969"},
    Gingerbread = {Mesh = "rbxassetid://88264801534032", Texture = "rbxassetid://112313804384676"}
}

function Kit.Group(Name: string, Parent: Instance?): Folder
    local Object: Folder = Instance.new("Folder")
    Object.Name = Name
    Object.Parent = Parent

    return Object
end

function Kit.Start(Name: string): Folder
    Kit.Seed = Random.new(24)

    return Kit.Group(Name)
end

function Kit.Finish(Folder: Folder): string
    local Root: Instance = Workspace:FindFirstChild("Christmas") or Kit.Group("Christmas", Workspace)
    local Old: Instance? = Root:FindFirstChild(Folder.Name)
    if Old then
        Old:Destroy()
    end

    Folder.Parent = Root
    Solids.Smooth(Folder)

    return `{#Folder:GetDescendants()} objects`
end

function Kit.Dress(Object: BasePart, Name: string, Look: string, Color: Color3?): ()
    Object.Name = Name
    Object.Anchored = true
    Object.CanCollide = false
    Object.CanTouch = false
    Object.CanQuery = false
    Object.CastShadow = false
    Object.Material = Looks[Look].Material
    Object.Color = Color or Looks[Look].Color
    Object.Reflectance = Looks[Look].Reflectance or 0
end

function Kit.Shape(Parent: Instance?, Kind: string, Look: string, Size: Vector3, CF: CFrame, Color: Color3?): Part
    local Object: Part = Instance.new("Part")
    Kit.Dress(Object, Kind, Look, Color)
    Object.Shape = Enum.PartType[Kind]
    Object.TopSurface = Enum.SurfaceType.Smooth
    Object.BottomSurface = Enum.SurfaceType.Smooth
    Object.Size = Size
    Object.CFrame = CF
    Object.Parent = Parent

    return Object
end

function Kit.Merge(Name: string, Look: string, Build: (Parent: Folder) -> ()): PartOperation
    local Parts: Folder = Kit.Group("Parts", Workspace)
    Build(Parts)

    local Rest: {Instance} = Parts:GetChildren()
    local Core: Part = Kit.Shape(Parts, "Block", Look, Vector3.one * 0.02, CFrame.new(Rest[1].Position), Rest[1].Color)
    local Object: PartOperation = Core:UnionAsync(Rest, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
    Kit.Dress(Object, Name, Look)
    Object.UsePartColor = false
    Parts:Destroy()
    Kit.Templates[Name] = Object

    return Object
end

function Kit.Stamp(Parent: Instance, Name: string, CF: CFrame, Size: Vector3?, Color: Color3?): BasePart
    local Object: BasePart = Kit.Templates[Name]:Clone()
    Object.Size = Size or Object.Size
    if Color then
        Object.Color = Color
        if Object:IsA("PartOperation") then
            Object.UsePartColor = true
        end
    end
    Object.CFrame = CF
    Object.Parent = Parent

    return Object
end

function Kit.Along(Start: Vector3, Direction: Vector3, Normal: Vector3, Length: number): CFrame
    return CFrame.fromMatrix(Start + Direction * Length / 2, Direction:Cross(Normal).Unit, Direction)
end

function Kit.StarPrism(Parent: Instance, CF: CFrame, Radius: number, Depth: number, Look: string, Color: Color3?): ()
    local Inner: number = Radius * 0.42
    local Tip: Vector3 = Vector3.new(0, Radius, 0)
    local Side: Vector3 = Vector3.new(math.sin(math.pi / 5) * Inner, math.cos(math.pi / 5) * Inner, 0)
    local Edge: Vector3 = Tip - Side
    local Foot: number = -Side:Dot(Edge.Unit)
    local Height: number = (Side + Edge.Unit * Foot).Magnitude

    for Index: number = 0, 4 do
        for _, Mirror: number in {-1, 1} do
            local Turn: CFrame = CF
                * CFrame.Angles(0, 0, Index * math.pi * 2 / 5)
                * CFrame.Angles(0, Mirror < 0 and math.pi or 0, 0)
            local Base: Vector3 = Side + Edge.Unit * Foot

            for _, v: {From: number, To: number} in {{From = Foot, To = Edge.Magnitude}, {From = Foot, To = 0}} do
                local Run: Vector3 = Edge.Unit * (v.To - v.From)
                if Run.Magnitude < 0.01 then
                    continue
                end

                local Up: Vector3 = -Base.Unit
                local Back: Vector3 = -Run.Unit
                local Middle: Vector3 = Base + Run / 2 - Base / 2
                Kit.Shape(
                    Parent,
                    "Wedge",
                    Look,
                    Vector3.new(Depth, Height, Run.Magnitude),
                    Turn * CFrame.fromMatrix(Middle, Up:Cross(Back), Up, Back),
                    Color
                )
            end
        end
    end
end

function Kit.BowLoop(Parent: Folder, Turn: number, Size: number, Width: number): ()
    local Loop: CFrame = CFrame.Angles(0, Turn, 0) * CFrame.new(0.38 * Size, 0.2, 0) * CFrame.Angles(0, 0, 0.42)

    for Step: number = 0, 5 do
        local Angle: number = Step * math.pi / 3
        local Next: number = Angle + math.pi / 3
        local From: Vector3 = Vector3.new(math.cos(Angle) * 0.4, math.sin(Angle) * 0.2, 0) * Size
        local To: Vector3 = Vector3.new(math.cos(Next) * 0.4, math.sin(Next) * 0.2, 0) * Size
        local Strip: Vector3 = Vector3.new(Width, 0.035, (To - From).Magnitude)
        Kit.Shape(Parent, "Block", "Satin", Strip, Loop * CFrame.lookAt((From + To) / 2, To))
    end
end

function Kit.Bulb(Parent: Instance, Position: Vector3, Size: number?): ()
    local Tilt: CFrame = CFrame.new(Position) * CFrame.Angles(math.pi / 4, 0, math.atan(math.sqrt(0.5)))
    Kit.Shape(Parent, "Block", "Glow", Vector3.one * 0.135 * (Size or 1), Tilt).Name = "Bulb"
end

function Kit.Glow(Parent: BasePart, Range: number, Brightness: number): ()
    local Object: PointLight = Instance.new("PointLight")
    Object.Color = Kit.Colors.Candlelight
    Object.Range = Range
    Object.Brightness = Brightness
    Object.Shadows = false
    Object.Parent = Parent
end

for Name: string, v: Source in Meshes do
    local Object: MeshPart = AssetService:CreateMeshPartAsync(Content.fromUri(v.Mesh), {
        CollisionFidelity = Enum.CollisionFidelity.Box,
        RenderFidelity = Enum.RenderFidelity.Automatic
    })
    Kit.Dress(Object, Name, v.Texture and "Paint" or "Needle", v.Texture and Color3.new(1, 1, 1) or nil)
    Object.TextureID = v.Texture or ""
    Kit.Templates[Name] = Object
end

Kit.Templates.Bauble = Solids.Ball()
Kit.Dress(Kit.Templates.Bauble, "Bauble", "Ball")

return Kit