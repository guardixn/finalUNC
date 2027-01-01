local AssetService: AssetService = game:GetService("AssetService")
local Workspace: Workspace = game:GetService("Workspace")

local Solids: any = ...

type Look = {
    Color: Color3,
    Material: Enum.Material,
    Transparency: number?,
    Reflectance: number?
}

type Shape = {
    Size: Vector3,
    Frame: CFrame,
    Kind: Enum.PartType?
}

type Asset = {
    Mesh: string,
    Texture: string,
    Size: Vector3,
    Turn: number?,
    Soft: boolean?
}

local Looks: {[string]: Look} = {
    Walnut = {Color = Color3.fromRGB(92, 58, 38), Material = Enum.Material.Wood},
    Oak = {Color = Color3.fromRGB(150, 104, 64), Material = Enum.Material.Wood},
    Pine = {Color = Color3.fromRGB(186, 140, 92), Material = Enum.Material.Wood},
    Dark = {Color = Color3.fromRGB(58, 37, 25), Material = Enum.Material.Wood},
    Boucle = {Color = Color3.fromRGB(206, 190, 164), Material = Enum.Material.Carpet},
    Velvet = {Color = Color3.fromRGB(58, 86, 66), Material = Enum.Material.Plaster},
    GreenPaint = {Color = Color3.fromRGB(44, 66, 52), Material = Enum.Material.Wood},
    Forest = {Color = Color3.fromRGB(48, 74, 56), Material = Enum.Material.Carpet},
    Wine = {Color = Color3.fromRGB(116, 36, 36), Material = Enum.Material.Carpet},
    Cream = {Color = Color3.fromRGB(230, 217, 192), Material = Enum.Material.Carpet},
    Mustard = {Color = Color3.fromRGB(184, 132, 52), Material = Enum.Material.Carpet},
    Cognac = {Color = Color3.fromRGB(116, 74, 48), Material = Enum.Material.Leather},
    Wax = {Color = Color3.fromRGB(238, 222, 190), Material = Enum.Material.SmoothPlastic},
    Paper = {Color = Color3.fromRGB(190, 176, 148), Material = Enum.Material.SmoothPlastic},
    Brass = {Color = Color3.fromRGB(176, 132, 66), Material = Enum.Material.Metal, Reflectance = 0.12},
    Iron = {Color = Color3.fromRGB(38, 36, 36), Material = Enum.Material.Metal},
    Ceramic = {Color = Color3.fromRGB(226, 214, 192), Material = Enum.Material.SmoothPlastic},
    Glass = {Color = Color3.fromRGB(206, 224, 226), Material = Enum.Material.Glass, Transparency = 0.6},
    Plastic = {Color = Color3.fromRGB(204, 192, 164), Material = Enum.Material.SmoothPlastic},
    Black = {Color = Color3.fromRGB(22, 21, 22), Material = Enum.Material.SmoothPlastic},
    Glow = {Color = Color3.fromRGB(255, 150, 72), Material = Enum.Material.Neon},
    Shade = {Color = Color3.fromRGB(166, 110, 80), Material = Enum.Material.Neon},
    Linen = {Color = Color3.fromRGB(236, 204, 158), Material = Enum.Material.Carpet, Transparency = 0.4},
    Clay = {Color = Color3.fromRGB(160, 88, 58), Material = Enum.Material.Sandstone},
    Leaf = {Color = Color3.fromRGB(62, 98, 54), Material = Enum.Material.SmoothPlastic},
    Hidden = {Color = Color3.new(1, 1, 1), Material = Enum.Material.SmoothPlastic, Transparency = 1}
}

local Assets: {[string]: Asset} = {
    Armchair = {
        Mesh = "rbxassetid://92035813826864",
        Texture = "rbxassetid://109994947911410",
        Size = Vector3.new(4.062, 5.435, 4.8),
        Soft = true
    },
    BeanBag = {
        Mesh = "rbxassetid://74731449207935",
        Texture = "rbxassetid://119382116780973",
        Size = Vector3.new(3.287, 3.2, 3.339),
        Soft = true
    },
    Beanie = {
        Mesh = "rbxassetid://128504632749490",
        Texture = "rbxassetid://135456241760512",
        Size = Vector3.new(0.996, 1.2, 0.984),
        Soft = true
    },
    Bed = {
        Mesh = "rbxassetid://92260296215668",
        Texture = "rbxassetid://84949048155992",
        Size = Vector3.new(5.2, 3.49, 7.387),
        Soft = true
    },
    BookStack = {
        Mesh = "rbxassetid://139289284272634",
        Texture = "rbxassetid://116800004272930",
        Size = Vector3.new(1.115, 1.1, 0.881)
    },
    Boots = {
        Mesh = "rbxassetid://109640907092432",
        Texture = "rbxassetid://99480848125806",
        Size = Vector3.new(1.586, 1.377, 1.7),
        Soft = true
    },
    Cat = {
        Mesh = "rbxassetid://120744959208859",
        Texture = "rbxassetid://126582179243119",
        Size = Vector3.new(1.541, 1.1, 1.458),
        Soft = true
    },
    Coat = {
        Mesh = "rbxassetid://114584798421491",
        Texture = "rbxassetid://105658343279394",
        Size = Vector3.new(2.105, 2.475, 1.1),
        Soft = true
    },
    CuckooClock = {
        Mesh = "rbxassetid://138145069159980",
        Texture = "rbxassetid://116719756375667",
        Size = Vector3.new(1.309, 2.182, 1)
    },
    DeskChair = {
        Mesh = "rbxassetid://87821974135451",
        Texture = "rbxassetid://79310576850410",
        Size = Vector3.new(2.41, 4.4, 2.785)
    },
    Fern = {
        Mesh = "rbxassetid://119599231878442",
        Texture = "rbxassetid://98218893025051",
        Size = Vector3.new(2.393, 3.4, 2.413)
    },
    FireTools = {
        Mesh = "rbxassetid://115207969475142",
        Texture = "rbxassetid://96823247814167",
        Size = Vector3.new(1.6, 1.837, 0.769)
    },
    FoldedBlanket = {
        Mesh = "rbxassetid://125826130962275",
        Texture = "rbxassetid://109512055815485",
        Size = Vector3.new(1.31, 0.9, 0.95),
        Soft = true
    },
    Globe = {
        Mesh = "rbxassetid://82235318596518",
        Texture = "rbxassetid://122818426287930",
        Size = Vector3.new(1.464, 2, 1.349)
    },
    Guitar = {
        Mesh = "rbxassetid://105146336532699",
        Texture = "rbxassetid://95498498933354",
        Size = Vector3.new(1.6, 3.651, 0.458)
    },
    Ivy = {
        Mesh = "rbxassetid://94462864169650",
        Texture = "rbxassetid://124954314896697",
        Size = Vector3.new(1.993, 1.597, 2)
    },
    Kettle = {
        Mesh = "rbxassetid://110559914643711",
        Texture = "rbxassetid://84676417962921",
        Size = Vector3.new(1.471, 1.6, 1.117)
    },
    Lantern = {
        Mesh = "rbxassetid://128534049885166",
        Texture = "rbxassetid://118070965403166",
        Size = Vector3.new(0.81, 2, 0.802)
    },
    Monstera = {
        Mesh = "rbxassetid://93243618159577",
        Texture = "rbxassetid://85488787736258",
        Size = Vector3.new(2.83, 5, 2.846)
    },
    Mug = {
        Mesh = "rbxassetid://94624927436060",
        Texture = "rbxassetid://77516101776151",
        Size = Vector3.new(0.8, 0.571, 0.573)
    },
    ParkaCoat = {
        Mesh = "rbxassetid://138939198956797",
        Texture = "rbxassetid://76158388722954",
        Size = Vector3.new(1.987, 2.468, 1.1),
        Soft = true
    },
    Pouf = {
        Mesh = "rbxassetid://130189235874582",
        Texture = "rbxassetid://118337938037718",
        Size = Vector3.new(1.804, 1.1, 1.806),
        Soft = true
    },
    Scarf = {
        Mesh = "rbxassetid://130799831470170",
        Texture = "rbxassetid://136964982830281",
        Size = Vector3.new(0.78, 1.601, 0.6),
        Soft = true
    },
    Snowshoe = {
        Mesh = "rbxassetid://125575645500743",
        Texture = "rbxassetid://108830252712310",
        Size = Vector3.new(0.625, 1.844, 0.3)
    },
    Teddy = {
        Mesh = "rbxassetid://120331387381301",
        Texture = "rbxassetid://94978751075560",
        Size = Vector3.new(1.547, 1.849, 1.4),
        Soft = true
    },
    Telescope = {
        Mesh = "rbxassetid://98915233584403",
        Texture = "rbxassetid://107717246515509",
        Size = Vector3.new(1.785, 3.548, 3)
    },
    ThrowPillow = {
        Mesh = "rbxassetid://80388012068989",
        Texture = "rbxassetid://120234778797279",
        Size = Vector3.new(1.468, 1.33, 0.8),
        Soft = true
    }
}

local Kit: {[string]: any} = {
    Root = Workspace:WaitForChild("Furniture"),
    Single = Solids.Single,
    Solids = Solids,
    Floor = 4,
    Loft = 16
}

local Covers: {Color3} = {
    Color3.fromRGB(104, 34, 32),
    Color3.fromRGB(42, 66, 50),
    Color3.fromRGB(36, 48, 70),
    Color3.fromRGB(96, 62, 38),
    Color3.fromRGB(150, 110, 58),
    Color3.fromRGB(66, 44, 34),
    Color3.fromRGB(188, 172, 140),
    Color3.fromRGB(78, 84, 88),
    Color3.fromRGB(88, 44, 58),
    Color3.fromRGB(124, 72, 42)
}
local Ornaments: {{any}} = {
    {"Globe", 0.62, 1.1},
    {"Ivy", 0.62, 1.3},
    {"Teddy", 0.62, 1.1},
    {"Lantern", 0.7, 0.9},
    {"Kettle", 0.7, 1.2}
}

local FlatRadius: number = 0.07
local ShadowSize: Vector3 = Vector3.new(0.2, 1, 2)

local Upright: CFrame = Solids.Upright
local Cache: {[string]: PartOperation} = {}
local Meshes: {[string]: MeshPart} = {}
local Shadows: boolean = true

local function Dress(Object: BasePart, Name: string, LookName: string, CF: CFrame, Tint: Color3?): ()
    local Look: Look, Sides: {number} = Looks[LookName], {Object.Size.X, Object.Size.Y, Object.Size.Z}
    table.sort(Sides)

    Object.Name = Name
    Object.Anchored = true
    Object.CanCollide = false
    Object.CanTouch = false
    Object.CanQuery = false
    Object.CastShadow = Shadows
        and not Look.Transparency
        and Look.Material ~= Enum.Material.Neon
        and Vector3.new(table.unpack(Sides)):Min(ShadowSize) == ShadowSize
    Object.Color = Tint or Look.Color
    Object.Material = Look.Material
    Object.Transparency = Look.Transparency or 0
    Object.Reflectance = Look.Reflectance or 0
    Object.CFrame = CF
end

local function Place(
    Parent: Instance,
    Name: string,
    LookName: string,
    CF: CFrame,
    Tint: Color3?,
    Key: string,
    Build: () -> PartOperation
): PartOperation
    if not Cache[Key] then
        Cache[Key] = Build()
        Cache[Key].UsePartColor = true
    end

    local Object: PartOperation = Cache[Key]:Clone()
    Dress(Object, Name, LookName, CF, Tint)
    Object.Parent = Parent

    return Object
end

function Kit.Area(Name: string, Shaded: boolean?): Folder
    Shadows = Shaded ~= false

    local Old: Instance? = Kit.Root:FindFirstChild(Name)
    if Old then
        Old:Destroy()
    end

    local Folder: Folder = Instance.new("Folder")
    Folder.Name = Name

    return Folder
end

function Kit.Finish(Folder: Folder): ()
    Solids.Fuse(Folder)
    Folder.Parent = Kit.Root
    Solids.Smooth(Folder)
end

function Kit.Group(Parent: Instance, Name: string): Model
    local Group: Model = Instance.new("Model")
    Group.Name = Name
    Group.Parent = Parent

    return Group
end

function Kit.Block(Parent: Instance, Name: string, LookName: string, Size: Vector3, CF: CFrame, Tint: Color3?): Part
    local Object: Part = Solids.Raw(Enum.PartType.Block, Size, CF)
    Dress(Object, Name, LookName, CF, Tint)
    Object.Parent = Parent

    return Object
end

function Kit.Wedge(Parent: Instance, Name: string, LookName: string, Size: Vector3, CF: CFrame, Tint: Color3?): Part
    local Object: Part = Solids.Raw(Enum.PartType.Wedge, Size, CF)
    Dress(Object, Name, LookName, CF, Tint)
    Object.Parent = Parent

    return Object
end

function Kit.Ball(
    Parent: Instance,
    Name: string,
    LookName: string,
    Diameter: number,
    CF: CFrame,
    Tint: Color3?
): PartOperation
    local Object: PartOperation = Place(Parent, Name, LookName, CF, Tint, "Ball", Solids.Ball)
    Object.Size *= Diameter
    Object:AddTag(Solids.Single)

    return Object
end

function Kit.Tube(
    Parent: Instance,
    Name: string,
    LookName: string,
    Height: number,
    Diameter: number,
    CF: CFrame,
    Tint: Color3?
): Part
    local Object: Part = Solids.Raw(Enum.PartType.Cylinder, Vector3.new(Height, Diameter, Diameter), CF * Upright)
    Dress(Object, Name, LookName, CF * Upright, Tint)
    Object.Parent = Parent

    return Object
end

function Kit.Rod(
    Parent: Instance,
    Name: string,
    LookName: string,
    From: Vector3,
    To: Vector3,
    Diameter: number,
    Tint: Color3?
): Part
    return Kit.Tube(
        Parent,
        Name,
        LookName,
        (To - From).Magnitude,
        Diameter,
        CFrame.lookAt((From + To) / 2, To, math.abs((To - From).Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis)
            * CFrame.Angles(math.pi / 2, 0, 0),
        Tint
    )
end

function Kit.Rounded(
    Parent: Instance,
    Name: string,
    LookName: string,
    Size: Vector3,
    CF: CFrame,
    Radius: number,
    Tint: Color3?
): PartOperation
    return Place(Parent, Name, LookName, CF, Tint, `Rounded {Size} {Radius}`, function(): PartOperation
        if Radius > FlatRadius then
            return Solids.Rounded(Size, Radius)
        end

        local Pieces: {BasePart}, Inner: Vector3 = {}, Size - Vector3.one * Radius * 2
        for _, Axis: Vector3 in {Vector3.xAxis, Vector3.yAxis, Vector3.zAxis} do
            local Step: Vector3 = Inner + (Size - Inner) * Axis
            table.insert(Pieces, Solids.Raw(Enum.PartType.Block, Step, CFrame.identity))
        end

        return Solids.Combine(Pieces)
    end)
end

function Kit.Turned(
    Parent: Instance,
    Name: string,
    LookName: string,
    Profile: {{number}},
    CF: CFrame,
    Tint: Color3?
): PartOperation
    local Keys: {string} = {}
    for _, v: {number} in Profile do
        table.insert(Keys, `{v[1]}/{v[2]}`)
    end

    local Low: number, High: number = Profile[1][2], Profile[#Profile][2]

    return Place(
        Parent,
        Name,
        LookName,
        CF * CFrame.new(0, (Low + High) / 2, 0),
        Tint,
        `Turned {table.concat(Keys, " ")}`,
        function(): PartOperation
            return Solids.Turn(Profile)
        end
    )
end

function Kit.Merge(
    Parent: Instance,
    Name: string,
    LookName: string,
    Shapes: {Shape},
    CF: CFrame,
    Key: string,
    Tint: Color3?
): PartOperation
    local Home: CFrame = CFrame.new(Shapes[1].Frame.Position)

    return Place(Parent, Name, LookName, CF * Home, Tint, `Merge {Key}`, function(): PartOperation
        local Pieces: {BasePart} = {Solids.Raw(Enum.PartType.Block, Vector3.one * 0.05, Home)}
        for _, v: Shape in Shapes do
            table.insert(Pieces, Solids.Raw(v.Kind or Enum.PartType.Block, v.Size, v.Frame))
        end

        return Solids.Combine(Pieces)
    end)
end

function Kit.Drape(
    Parent: Instance,
    Name: string,
    LookName: string,
    Path: {Vector2},
    Width: number,
    CF: CFrame,
    Tint: Color3?,
    BandTint: Color3?
): Model
    local Group: Model = Kit.Group(Parent, Name)
    local Ribs: number = math.round(Width / 0.3)
    local Wool: {Shape}, Bands: {Shape}, Fringe: {Shape} = {}, {}, {}
    local Keys: {string} = {}

    for _, v: Vector2 in Path do
        table.insert(Keys, `{v}`)
    end

    for Index = 2, #Path do
        local From: Vector2, To: Vector2 = Path[Index - 1], Path[Index]
        local Edge: boolean = Index == 3 or Index == #Path - 1
        local Turn: CFrame = CFrame.new((From.X + To.X) / 2, (From.Y + To.Y) / 2, 0)
            * CFrame.Angles(0, 0, math.atan2(To.Y - From.Y, To.X - From.X))

        for Rib = 1, Ribs do
            local Offset: number = (Rib - (Ribs + 1) / 2) * Width / Ribs
            table.insert(Edge and Bands or Wool, {
                Size = Vector3.new((To - From).Magnitude + 0.06, Rib % 2 == 0 and 0.14 or 0.28, Width / Ribs + 0.01),
                Frame = Turn * CFrame.new(0, 0, Offset)
            })
        end
    end

    for _, End: number in {1, #Path} do
        for Rib = 1, Ribs do
            local Offset: number = (Rib - (Ribs + 1) / 2) * Width / Ribs
            table.insert(Fringe, {
                Size = Vector3.new(0.09, 0.42, 0.09),
                Frame = CFrame.new(Path[End].X, Path[End].Y - 0.2, Offset)
                    * CFrame.Angles(math.sin(Rib * 2.3) * 0.16, 0, math.cos(Rib * 1.7) * 0.12)
            })
        end
    end

    local Key: string = `{table.concat(Keys, " ")} {Width}`
    Kit.Merge(Group, "Wool", LookName, Wool, CF, `Wool {Key}`, Tint).CastShadow = false
    Kit.Merge(Group, "Bands", LookName, Bands, CF, `Bands {Key}`, BandTint or Tint).CastShadow = false
    Kit.Merge(Group, "Fringe", LookName, Fringe, CF, `Fringe {Key}`, BandTint or Tint).CastShadow = false

    return Group
end

function Kit.Mesh(
    Parent: Instance,
    Name: string,
    Key: string,
    Size: Vector3 | number,
    CF: CFrame,
    LookName: string?,
    Tint: Color3?
): MeshPart
    local Source: Asset = Assets[Key]
    if not Meshes[Key] then
        Meshes[Key] = AssetService:CreateMeshPartAsync(Content.fromUri(Source.Mesh), {
            CollisionFidelity = Enum.CollisionFidelity.Box,
            RenderFidelity = Enum.RenderFidelity.Automatic
        })
    end

    local Object: MeshPart = Meshes[Key]:Clone()
    Object.Size = type(Size) == "number" and Source.Size * Size or Size :: Vector3
    Dress(
        Object,
        Name,
        LookName or "Paper",
        CF * CFrame.new(0, Object.Size.Y / 2, 0) * CFrame.Angles(0, math.rad(Source.Turn or 0), 0),
        Tint
    )
    if not LookName then
        Object.Color = Color3.new(1, 1, 1)
        Object.Material = Source.Soft and Enum.Material.Fabric or Enum.Material.SmoothPlastic
        Object.TextureID = Source.Texture
    end

    if Tint and not LookName then
        local Surface: SurfaceAppearance = Instance.new("SurfaceAppearance")
        Surface.ColorMap = Source.Texture
        Surface.Color = Tint
        Surface.Parent = Object
    end

    Object.Parent = Parent

    return Object
end

function Kit.Solid(Parent: Instance, Size: Vector3, CF: CFrame): Part
    local Object: Part = Kit.Block(Parent, "Solid", "Hidden", Size, CF)
    Object.CanCollide = true

    return Object
end

function Kit.Seat(Parent: Instance, CF: CFrame): Seat
    local Object: Seat = Instance.new("Seat")
    Object.Size = Vector3.new(1.8, 0.4, 1.8)
    Object.TopSurface = Enum.SurfaceType.Smooth
    Dress(Object, "Seat", "Hidden", CF * CFrame.new(0, -0.2, 0))
    Object.CanCollide = true
    Object.Parent = Parent

    return Object
end

function Kit.Yarn(Parent: Instance, CF: CFrame, Scale: number): ()
    local Group: Model = Kit.Group(Parent, "Yarn")
    local Wools: {Color3} = {
        Color3.fromRGB(150, 46, 42),
        Color3.fromRGB(226, 208, 174),
        Color3.fromRGB(62, 96, 70),
        Color3.fromRGB(196, 146, 66),
        Color3.fromRGB(196, 178, 150)
    }

    Kit.Turned(
        Group,
        "Basket",
        "Cream",
        {{1.1 * Scale, 0}, {1.7 * Scale, 0.5 * Scale}, {1.6 * Scale, 0.86 * Scale}},
        CF,
        Color3.fromRGB(150, 106, 62)
    )
    Kit.Turned(
        Group,
        "Rim",
        "Cream",
        {{1.72 * Scale, 0}, {1.76 * Scale, 0.06 * Scale}, {1.68 * Scale, 0.14 * Scale}},
        CF * CFrame.new(0, 0.82 * Scale, 0),
        Color3.fromRGB(122, 82, 46)
    )
    for Index: number, Wool: Color3 in Wools do
        local Angle: number, Reach: number = Index * 1.57, Index < 5 and 0.42 or 0
        Kit.Ball(
            Group,
            "Ball",
            "Cream",
            0.74 * Scale,
            CF
                * CFrame.new(
                    math.cos(Angle) * Reach * Scale,
                    (Index < 5 and 1 or 1.36) * Scale,
                    math.sin(Angle) * Reach * Scale
                ),
            Wool
        )
    end

    for _, Side: number in {-1, 1} do
        local Needle: CFrame = CF
            * CFrame.new(Side * 0.1 * Scale, 1.3 * Scale, 0)
            * CFrame.Angles(math.rad(24), 0, math.rad(Side * -28))
        Kit.Tube(Group, "Needle", "Pine", 1.8 * Scale, 0.07 * Scale, Needle * CFrame.new(0, 0.5 * Scale, 0))
        Kit.Ball(Group, "NeedleHead", "Wine", 0.15 * Scale, Needle * CFrame.new(0, 1.4 * Scale, 0))
    end
end

function Kit.Slippers(Parent: Instance, CF: CFrame): ()
    local Group: Model = Kit.Group(Parent, "Slippers")
    for _, Side: number in {-1, 1} do
        local Shoe: CFrame = CF * CFrame.new(Side * 0.36, 0, Side * 0.08) * CFrame.Angles(0, Side * -0.12, 0)
        Kit.Rounded(Group, "Sole", "Cognac", Vector3.new(0.56, 0.12, 1.24), Shoe * CFrame.new(0, 0.06, 0), 0.05)
        Kit.Rounded(Group, "Toe", "Wine", Vector3.new(0.6, 0.4, 0.72), Shoe * CFrame.new(0, 0.24, -0.26), 0.18)
        Kit.Rounded(Group, "Wool", "Cream", Vector3.new(0.58, 0.2, 0.94), Shoe * CFrame.new(0, 0.18, 0.14), 0.09)
    end
end

function Kit.Fur(Parent: Instance, CF: CFrame, Scale: number): ()
    local Tufts: {Shape} = {}
    for Index = 0, 9 do
        local Angle: number, Wide: number = Index * math.pi / 5, 1.5 + math.sin(Index * 2.6) * 0.4
        table.insert(Tufts, {
            Size = Vector3.new(0.22 - Index % 3 * 0.03, Wide, Wide) * Scale,
            Frame = CFrame.new(math.cos(Angle) * 1.7 * Scale, 0.09, math.sin(Angle) * 1.05 * Scale) * Upright,
            Kind = Enum.PartType.Cylinder
        })
    end

    table.insert(Tufts, {
        Size = Vector3.new(0.24, 2.6, 2.6) * Scale,
        Frame = CFrame.new(0.4 * Scale, 0.09, 0) * Upright,
        Kind = Enum.PartType.Cylinder
    })
    table.insert(Tufts, {
        Size = Vector3.new(0.23, 2.4, 2.4) * Scale,
        Frame = CFrame.new(-0.6 * Scale, 0.09, 0) * Upright,
        Kind = Enum.PartType.Cylinder
    })
    Kit.Merge(Parent, "Sheepskin", "Cream", Tufts, CF, `Fur {Scale}`)
end

function Kit.Cookies(Parent: Instance, CF: CFrame): ()
    local Group: Model = Kit.Group(Parent, "Cookies")
    local Chips: {Shape} = {}
    for Index = 1, 7 do
        local Angle: number, Reach: number = Index * 2.4, 0.07 + Index % 3 * 0.06
        table.insert(Chips, {
            Size = Vector3.new(0.1, 0.07, 0.08),
            Frame = CFrame.new(math.cos(Angle) * Reach, 0.11, math.sin(Angle) * Reach) * CFrame.Angles(0.2, Index, 0)
        })
    end

    Kit.Turned(Group, "Plate", "Ceramic", {{0.9, 0}, {1.6, 0.1}, {1.66, 0.14}}, CF)
    for Index = 0, 8 do
        local Low: boolean = Index < 6
        local Angle: number, Reach: number = Index * (Low and 1.047 or 2.094), Low and 0.48 or 0.24
        local Spot: CFrame = CF
            * CFrame.new(math.cos(Angle) * Reach, Low and 0.13 or 0.27, math.sin(Angle) * Reach)
            * CFrame.Angles(math.sin(Index * 2) * 0.12, Index * 1.3, math.cos(Index * 3) * 0.12)
        Kit.Turned(
            Group,
            "Cookie",
            "Clay",
            {{0.48, 0}, {0.54, 0.05}, {0.42, 0.12}},
            Spot,
            Index % 3 == 0 and Color3.fromRGB(150, 92, 48) or Color3.fromRGB(190, 134, 78)
        )
        Kit.Merge(
            Group,
            "Chips",
            "Wax",
            Chips,
            Spot,
            "CookieChips",
            Index % 3 == 0 and Color3.fromRGB(240, 226, 200) or Color3.fromRGB(58, 32, 20)
        )
    end
end

function Kit.Shade(Parent: Instance, Bottom: number, Top: number, Height: number, CF: CFrame): ()
    Kit.Turned(Parent, "Shade", "Shade", {{Bottom - 0.06, 0.02}, {Top - 0.06, Height - 0.02}}, CF)
    Kit.Turned(Parent, "ShadeCloth", "Linen", {{Bottom, 0}, {Top, Height}}, CF)
    Kit.Turned(
        Parent,
        "TrimLow",
        "Wax",
        {{Bottom + 0.06, 0}, {Bottom + 0.03, 0.08}},
        CF * CFrame.new(0, -0.04, 0),
        Color3.fromRGB(214, 190, 150)
    )
    Kit.Turned(
        Parent,
        "TrimHigh",
        "Wax",
        {{Top + 0.05, 0}, {Top + 0.02, 0.07}},
        CF * CFrame.new(0, Height - 0.03, 0),
        Color3.fromRGB(214, 190, 150)
    )
end

function Kit.Light(Parent: BasePart, Brightness: number, Range: number, Shadows: boolean): PointLight
    local Light: PointLight = Instance.new("PointLight")
    Light.Name = "WarmLight"
    Light.Color = Color3.fromRGB(255, 178, 102)
    Light.Brightness = Brightness
    Light.Range = Range
    Light.Shadows = Shadows
    Light.Parent = Parent

    return Light
end

local function Book(Parent: Instance, Shuffle: Random, CF: CFrame, Size: Vector3): ()
    local Cover: Color3 = Covers[Shuffle:NextInteger(1, #Covers)]
    local Object: Part = Kit.Block(
        Parent,
        "Book",
        "Cognac",
        Size,
        CF,
        Cover:Lerp(Color3.new(0.5, 0.45, 0.4), Shuffle:NextNumber(0, 0.25))
    )
    Object.CastShadow = false
    if Shuffle:NextNumber() < 0.6 then
        Kit.Block(
            Parent,
            "Label",
            Shuffle:NextNumber() < 0.6 and "Brass" or "Paper",
            Vector3.new(Size.X * 0.84, Size.Y * Shuffle:NextNumber(0.05, 0.24), 0.02),
            CF * CFrame.new(0, Size.Y * Shuffle:NextNumber(0.1, 0.32), -Size.Z / 2)
        )
    end
end

local function Row(Parent: Instance, Shuffle: Random, CF: CFrame, Width: number, Height: number): ()
    local X: number = 0.05
    local Special: number = Shuffle:NextNumber(0.2, 0.7) * Width
    local Placed: boolean = false

    while X < Width - 0.16 do
        if not Placed and X > Special and X < Width - 1.5 then
            Placed = true
            local Ornament: {any} = Ornaments[Shuffle:NextInteger(1, #Ornaments)]
            if Shuffle:NextNumber() < 0.55 then
                Kit.Mesh(
                    Parent,
                    Ornament[1],
                    Ornament[1],
                    Ornament[2],
                    CF
                        * CFrame.new(X + Ornament[3] / 2 + 0.1, 0, 0.05)
                        * CFrame.Angles(0, Shuffle:NextNumber(-0.4, 0.4), 0)
                )
                X += Ornament[3] + 0.24
                continue
            end

            local Level: number = 0
            for _ = 1, Shuffle:NextInteger(3, 5) do
                local Thick: number = Shuffle:NextNumber(0.16, 0.28)
                Book(
                    Parent,
                    Shuffle,
                    CF
                        * CFrame.new(X + 0.72, Level + Thick / 2, 0)
                        * CFrame.Angles(0, Shuffle:NextNumber(-0.12, 0.12), -math.pi / 2),
                    Vector3.new(Thick, Shuffle:NextNumber(1.1, 1.36), 0.95)
                )
                Level += Thick
            end

            Kit.Ball(Parent, "Marble", "Brass", 0.3, CF * CFrame.new(X + 0.72, Level + 0.15, -0.1))
            X += 1.5
            continue
        end

        local Thick: number = math.min(Shuffle:NextNumber(0.15, 0.38), Width - X)
        local Tall: number = Height * Shuffle:NextNumber(0.66, 0.92)
        local Lean: boolean = Shuffle:NextNumber() < 0.06 and X < Width - 1
        Book(
            Parent,
            Shuffle,
            CF
                * CFrame.new(X + Thick / 2 + (Lean and Tall * 0.11 or 0), Tall / 2, Shuffle:NextNumber(-0.08, 0.06))
                * CFrame.Angles(0, 0, Lean and 0.2 or 0),
            Vector3.new(Thick - 0.012, Tall, Shuffle:NextNumber(0.9, 1.12))
        )
        X += Thick + (Lean and Tall * 0.2 or 0)
    end
end

function Kit.Bookcase(Parent: Instance, Seed: number, CF: CFrame, Width: number, Levels: number): ()
    local Group: Model = Kit.Group(Parent, "Bookcase")
    local Shuffle: Random = Random.new(Seed)
    local Step: number = 1.78
    local Low: number = 2.7
    local Height: number = Low + Levels * Step + 0.2
    local Frame: {any} = {
        {Size = Vector3.new(0.26, Height, 1.6), Frame = CFrame.new(-Width / 2 + 0.13, Height / 2, 0)},
        {Size = Vector3.new(0.26, Height, 1.6), Frame = CFrame.new(Width / 2 - 0.13, Height / 2, 0)},
        {Size = Vector3.new(Width - 0.1, 0.4, 1.66), Frame = CFrame.new(0, 0.2, -0.02)},
        {Size = Vector3.new(Width + 0.1, 0.18, 1.74), Frame = CFrame.new(0, Low - 0.05, -0.04)}
    }

    for Index = 1, Levels do
        table.insert(Frame, {
            Size = Vector3.new(Width - 0.3, 0.14, 1.5),
            Frame = CFrame.new(0, Low + Index * Step - 0.03, 0.02)
        })
    end

    Kit.Merge(Group, "Frame", "Walnut", Frame, CF, `Bookcase {Width} {Levels}`)
    Kit.Rounded(
        Group,
        "Cornice",
        "Walnut",
        Vector3.new(Width + 0.4, 0.34, 1.96),
        CF * CFrame.new(0, Height + 0.12, -0.08),
        0.1
    )
    Kit.Rounded(
        Group,
        "Crown",
        "Walnut",
        Vector3.new(Width + 0.16, 0.2, 1.76),
        CF * CFrame.new(0, Height - 0.12, -0.04),
        0.06
    )
    Kit.Block(
        Group,
        "Panel",
        "Dark",
        Vector3.new(Width - 0.2, Height - 0.2, 0.08),
        CF * CFrame.new(0, Height / 2, 0.72)
    )

    for _, Side: number in {-1, 1} do
        local Door: CFrame = CF * CFrame.new(Side * (Width / 4 - 0.04), 1.5, -0.72)
        Kit.Rounded(
            Group,
            "Door",
            "Walnut",
            Vector3.new(Width / 2 - 0.24, 2.06, 0.14),
            Door,
            0.04,
            Color3.fromRGB(108, 70, 46)
        )
        Kit.Rounded(
            Group,
            "DoorPanel",
            "Walnut",
            Vector3.new(Width / 2 - 0.96, 1.36, 0.1),
            Door * CFrame.new(0, 0, -0.05),
            0.045
        )
        Kit.Ball(Group, "Knob", "Brass", 0.17, Door * CFrame.new(-Side * (Width / 4 - 0.34), 0.3, -0.14))
    end

    for Index = 0, Levels - 1 do
        Row(
            Group,
            Shuffle,
            CF * CFrame.new(-Width / 2 + 0.28, Low + 0.04 + Index * Step, 0.04),
            Width - 0.56,
            Step - 0.16
        )
    end

    Kit.Solid(Group, Vector3.new(Width, Height, 1.7), CF * CFrame.new(0, Height / 2, 0))
end

-- A wooden chair that looks to -Z. The front edge is where the knees of a player bend
function Kit.Chair(Parent: Instance, CF: CFrame, Tint: Color3?): Seat
    local Group: Model = Kit.Group(Parent, "Chair")
    local Slats: {Shape} = {}
    for Index = -2, 2 do
        table.insert(Slats, {Size = Vector3.new(0.2, 2.3, 0.12), Frame = CFrame.new(Index * 0.42, 4.1, 0.98)})
    end

    Kit.Rounded(Group, "Seat", "Oak", Vector3.new(2.5, 0.26, 2), CF * CFrame.new(0, 1.98, 0.1), 0.09)
    Kit.Rounded(Group, "Cushion", "Forest", Vector3.new(2.2, 0.26, 1.7), CF * CFrame.new(0, 2.18, 0.05), 0.12, Tint)
    Kit.Merge(Group, "Slats", "Oak", Slats, CF, "ChairSlats")
    Kit.Rounded(Group, "Top", "Oak", Vector3.new(2.6, 0.5, 0.26), CF * CFrame.new(0, 5.3, 1), 0.1)
    for _, X: number in {-1.08, 1.08} do
        Kit.Rounded(Group, "Post", "Oak", Vector3.new(0.26, 5.2, 0.26), CF * CFrame.new(X, 2.6, 0.98), 0.06)
        Kit.Turned(Group, "Leg", "Oak", {{0.2, 0}, {0.3, 0.3}, {0.24, 0.5}, {0.34, 1.5}, {0.28, 1.88}}, CF * CFrame.new(X, 0, -0.68))
        Kit.Rounded(Group, "Rung", "Oak", Vector3.new(0.14, 0.14, 1.6), CF * CFrame.new(X, 0.8, 0.15), 0.04)
    end

    Kit.Solid(Group, Vector3.new(2.4, 5.4, 0.3), CF * CFrame.new(0, 2.7, 0.98))
    Kit.Solid(Group, Vector3.new(2.4, 1.9, 1.7), CF * CFrame.new(0, 0.95, 0.15))

    return Kit.Seat(Group, CF * CFrame.new(0, 2.32, -0.27))
end

-- A table for two players. White sits at +Z. The server plays with everything that has the tag ChessTable
function Kit.ChessTable(Parent: Instance, CF: CFrame): ()
    local Group: Model = Kit.Group(Parent, "ChessTable")
    local Cell: number, High: number = 0.5, 3.3
    local Squares: {Shape} = {}
    for Index = 0, 63 do
        if (Index + Index // 8) % 2 == 0 then
            table.insert(Squares, {
                Size = Vector3.new(Cell, 0.02, Cell),
                Frame = CFrame.new((Index % 8 - 3.5) * Cell, 0, (3.5 - Index // 8) * Cell)
            })
        end
    end

    Kit.Rounded(Group, "Top", "Walnut", Vector3.new(5.3, 0.3, 5.3), CF * CFrame.new(0, High - 0.15, 0), 0.1)
    Kit.Rounded(Group, "Frame", "Oak", Vector3.new(4.5, 0.12, 4.5), CF * CFrame.new(0, High + 0.02, 0), 0.05)
    Kit.Block(Group, "Field", "Pine", Vector3.new(Cell * 8, 0.08, Cell * 8), CF * CFrame.new(0, High + 0.06, 0), Color3.fromRGB(214, 178, 128))
    Kit.Merge(Group, "Squares", "Walnut", Squares, CF * CFrame.new(0, High + 0.096, 0), "ChessField", Color3.fromRGB(112, 70, 44))
    Kit.Turned(
        Group,
        "Stem",
        "Walnut",
        {{2, 0}, {1.9, 0.16}, {0.9, 0.36}, {0.6, 0.9}, {0.9, 1.5}, {0.6, 2.1}, {1.8, 2.9}, {1.8, High - 0.3}},
        CF
    )
    Kit.Solid(Group, Vector3.new(5.2, 0.5, 5.2), CF * CFrame.new(0, High - 0.2, 0))
    Kit.Solid(Group, Vector3.new(1.4, High, 1.4), CF * CFrame.new(0, High / 2, 0))

    for _, White: boolean in {true, false} do
        local Place: CFrame = CF * CFrame.Angles(0, White and 0 or math.pi, 0) * CFrame.new(0, 0, 3.75)
        local Seat: Seat = Kit.Chair(Group, Place, White and Color3.fromRGB(206, 190, 160) or Color3.fromRGB(70, 42, 34))
        Seat.Name = White and "White" or "Black"
        Seat:SetAttribute("Action", White and "Play white" or "Play black")
        Seat.Parent = Group
    end

    Group:AddTag("ChessTable")
end

return Kit
