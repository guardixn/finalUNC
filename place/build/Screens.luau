local AssetService: AssetService = game:GetService("AssetService")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

type Asset = {
    Name: string,
    Mesh: number,
    Texture: number,
    Size: Vector3,
    Offset: Vector3
}

local Assets: {[string]: {Asset}} = {
    Alarm = {
        {
            Name = "Body",
            Mesh = 137809165167753,
            Texture = 131266560800264,
            Size = Vector3.new(2.943, 4, 2.466),
            Offset = Vector3.new(0.009048, -0.003342, 0.003448)
        }
    },
    Ball = {
        {
            Name = "Body",
            Mesh = 97800433627791,
            Texture = 134005518100231,
            Size = Vector3.new(4, 3.627, 3.821),
            Offset = Vector3.new(0.004057, -0.004532, 0.001923)
        }
    },
    Bear = {
        {
            Name = "Head",
            Mesh = 81216319588828,
            Texture = 97626892250108,
            Size = Vector3.new(3.118, 2.706, 3.333),
            Offset = Vector3.new(0.01543, 1.639, -0.2088)
        },
        {
            Name = "Body",
            Mesh = 96400289475909,
            Texture = 123057638980264,
            Size = Vector3.new(4.522, 3.983, 3.658),
            Offset = Vector3.new(0.007917, -1.017, 0.06552)
        }
    },
    Cat = {
        {
            Name = "Body",
            Mesh = 96516904818073,
            Texture = 124339632927234,
            Size = Vector3.new(2.682, 4, 2.576),
            Offset = Vector3.new(0.03084, -0.001312, 0.01578)
        }
    },
    Clock = {
        {
            Name = "Body",
            Mesh = 135866632067633,
            Texture = 93881588031420,
            Size = Vector3.new(3.483, 4, 2.277),
            Offset = Vector3.new(0.003542, -0.002686, 0.00769)
        }
    },
    Computer = {
        {
            Name = "Body",
            Mesh = 140539320800154,
            Texture = 115524949084321,
            Size = Vector3.new(3.216, 3.639, 4),
            Offset = Vector3.new(-0.002423, -0.003586, 0.004608)
        }
    },
    Crow = {
        {
            Name = "Body",
            Mesh = 95692890207250,
            Texture = 90373410280798,
            Size = Vector3.new(2.301, 4, 3.423),
            Offset = Vector3.new(0.005526, -0.002808, -0.001648)
        }
    },
    Dog = {
        {
            Name = "Body",
            Mesh = 74105462870022,
            Texture = 136751082883789,
            Size = Vector3.new(2.609, 4, 3.512),
            Offset = Vector3.new(0.006029, -0.005463, 0.01474)
        }
    },
    Elf = {
        {
            Name = "Head",
            Mesh = 92256951479517,
            Texture = 97014330364377,
            Size = Vector3.new(3.615, 3.019, 2.971),
            Offset = Vector3.new(0.002301, 1.483, 0.007393)
        },
        {
            Name = "Body",
            Mesh = 74418489640020,
            Texture = 135933628802256,
            Size = Vector3.new(3.528, 3.267, 2.412),
            Offset = Vector3.new(0.009952, -1.374, -0.02637)
        }
    },
    Fish = {
        {
            Name = "Body",
            Mesh = 77856381259975,
            Texture = 89161429337862,
            Size = Vector3.new(3.973, 3.064, 4),
            Offset = Vector3.new(0.007232, -0.009186, 0.003235)
        }
    },
    Gingerbread = {
        {
            Name = "Body",
            Mesh = 128908426920884,
            Texture = 98898256470981,
            Size = Vector3.new(4, 3.242, 2.867),
            Offset = Vector3.new(0.01791, -0.003891, 0.00593)
        }
    },
    Goose = {
        {
            Name = "Body",
            Mesh = 104343371026174,
            Texture = 93236496683583,
            Size = Vector3.new(1.967, 4, 3.049),
            Offset = Vector3.new(0.003132, -0.004517, 0.01267)
        }
    },
    Hotel = {
        {
            Name = "Body",
            Mesh = 88751703765952,
            Texture = 125039701653975,
            Size = Vector3.new(3.808, 2.706, 4),
            Offset = Vector3.new(0.002037, -0.01831, 0.011)
        }
    },
    House = {
        {
            Name = "Body",
            Mesh = 71548571049057,
            Texture = 98683270472903,
            Size = Vector3.new(4, 3.223, 3.06),
            Offset = Vector3.new(0.01163, -0.01476, -0.002319)
        }
    },
    Jar = {
        {
            Name = "Body",
            Mesh = 122449532509690,
            Texture = 97530050853197,
            Size = Vector3.new(2.69, 4, 2.678),
            Offset = Vector3.new(0, -0.005295, 0.004364)
        }
    },
    Map = {
        {
            Name = "Body",
            Mesh = 82652884561072,
            Texture = 96451957832742,
            Size = Vector3.new(5.548, 5, 5.136),
            Offset = Vector3.new(0.00758, -0.01099, 0.01495)
        }
    },
    Mittens = {
        {
            Name = "Body",
            Mesh = 117706278197570,
            Texture = 87415676901410,
            Size = Vector3.new(4, 3.07, 1.691),
            Offset = Vector3.new(0.005058, -0.005142, -0.005829)
        }
    },
    Moose = {
        {
            Name = "Body",
            Mesh = 89599288738587,
            Texture = 129228060315789,
            Size = Vector3.new(3.092, 4, 3.557),
            Offset = Vector3.new(0.004329, -0.007278, 0.01033)
        }
    },
    Mountain = {
        {
            Name = "Body",
            Mesh = 91520882645203,
            Texture = 72945356178332,
            Size = Vector3.new(3.995, 4.29, 4),
            Offset = Vector3.new(0.007151, -0.006271, 0.003754)
        }
    },
    Mousse = {
        {
            Name = "Body",
            Mesh = 83947691347461,
            Texture = 138402004849059,
            Size = Vector3.new(2.962, 4, 1.141),
            Offset = Vector3.new(0.005678, -0.002457, 0.007538)
        }
    },
    Mug = {
        {
            Name = "Body",
            Mesh = 85078820055309,
            Texture = 102752363740685,
            Size = Vector3.new(4, 3.679, 2.652),
            Offset = Vector3.new(-0.009631, -0.006592, -0.002908)
        }
    },
    Owl = {
        {
            Name = "Body",
            Mesh = 115623802928688,
            Texture = 105610276507639,
            Size = Vector3.new(3.785, 4, 3.013),
            Offset = Vector3.new(0.01325, -0.003922, 0.003435)
        }
    },
    Penguin = {
        {
            Name = "Body",
            Mesh = 137026016100965,
            Texture = 121710267113940,
            Size = Vector3.new(4, 5.262, 3.957),
            Offset = Vector3.new(0.007902, -0.01001, 0.005414)
        },
        {
            Name = "LeftWing",
            Mesh = 101090875374740,
            Texture = 138447525711773,
            Size = Vector3.new(0.8905, 1.24, 0.6035),
            Offset = Vector3.new(-1.226, -1.267, 0.0148)
        },
        {
            Name = "RightWing",
            Mesh = 114003333754026,
            Texture = 140497606868486,
            Size = Vector3.new(0.896, 1.239, 0.6022),
            Offset = Vector3.new(1.239, -1.267, 0.01335)
        }
    },
    Piano = {
        {
            Name = "Body",
            Mesh = 116474014045344,
            Texture = 103477942734267,
            Size = Vector3.new(3.841, 4, 3.79),
            Offset = Vector3.new(0.005263, -0.004562, 0.002502)
        },
        {
            Name = "Body",
            Mesh = 84481116059816,
            Texture = 107777951992979,
            Size = Vector3.new(3.494, 4, 3.834),
            Offset = Vector3.new(0.01846, -0.009033, 0)
        }
    },
    Pine1 = {
        {
            Name = "Body",
            Mesh = 78467942975330,
            Texture = 94676570293188,
            Size = Vector3.new(1.879, 4, 1.858),
            Offset = Vector3.new(0, 0, 0)
        }
    },
    Pine2 = {
        {
            Name = "Body",
            Mesh = 94351691728102,
            Texture = 75292677549717,
            Size = Vector3.new(2.702, 4, 2.503),
            Offset = Vector3.new(0, 0, 0)
        }
    },
    Pine3 = {
        {
            Name = "Body",
            Mesh = 88128599633745,
            Texture = 116950718168546,
            Size = Vector3.new(2.606, 4, 2.615),
            Offset = Vector3.new(0, 0, 0)
        }
    },
    Plow = {
        {
            Name = "Body",
            Mesh = 89787361840615,
            Texture = 84582296624444,
            Size = Vector3.new(2.708, 3.092, 4),
            Offset = Vector3.new(0.004656, 0.002182, -0.009155)
        }
    },
    Reindeer = {
        {
            Name = "Body",
            Mesh = 131162715695486,
            Texture = 118489939762036,
            Size = Vector3.new(3.27, 4, 3.337),
            Offset = Vector3.new(0, -0.00502, -0.003601)
        }
    },
    Robot = {
        {
            Name = "Body",
            Mesh = 100519170526437,
            Texture = 117453064504038,
            Size = Vector3.new(2.709, 4, 2.698),
            Offset = Vector3.new(0.004646, -0.008987, 0)
        }
    },
    Scarf = {
        {
            Name = "Body",
            Mesh = 85092996277982,
            Texture = 132253182276216,
            Size = Vector3.new(4, 2.138, 3.684),
            Offset = Vector3.new(0.008926, -0.00769, 0.01031)
        }
    },
    Shovel = {
        {
            Name = "Body",
            Mesh = 101033504209040,
            Texture = 87025069776115,
            Size = Vector3.new(1.364, 0.5317, 4),
            Offset = Vector3.new(0.0058, -0.006805, 0.003693)
        }
    },
    Sled = {
        {
            Name = "Body",
            Mesh = 70810021964557,
            Texture = 98599612810600,
            Size = Vector3.new(1.9, 1.497, 4),
            Offset = Vector3.new(0.00313, -0.003235, 0.007144)
        }
    },
    Snail = {
        {
            Name = "Body",
            Mesh = 135193489498174,
            Texture = 120154521145805,
            Size = Vector3.new(2.693, 2.426, 4),
            Offset = Vector3.new(0.00506, -0.003235, 0.01166)
        }
    },
    Snowman = {
        {
            Name = "Head",
            Mesh = 112684691836758,
            Texture = 117213532592283,
            Size = Vector3.new(2.459, 2.088, 2.245),
            Offset = Vector3.new(-0.2147, 1.073, -0.1802)
        },
        {
            Name = "Body",
            Mesh = 120670373570942,
            Texture = 106920745398589,
            Size = Vector3.new(4, 4.186, 2.793),
            Offset = Vector3.new(0.00771, -0.04141, 0.004004)
        }
    },
    Socks = {
        {
            Name = "Body",
            Mesh = 136225273484552,
            Texture = 138713874743100,
            Size = Vector3.new(3.741, 4, 2.718),
            Offset = Vector3.new(0.005608, 0, -0.001585)
        }
    },
    Sofa = {
        {
            Name = "Body",
            Mesh = 76523075043069,
            Texture = 128721308416496,
            Size = Vector3.new(4, 2.27, 2.332),
            Offset = Vector3.new(0.002815, 0, 0)
        }
    },
    Squirrel = {
        {
            Name = "Body",
            Mesh = 82444068854377,
            Texture = 116056523735303,
            Size = Vector3.new(3.222, 3.787, 4),
            Offset = Vector3.new(0.002752, 0.002167, 0)
        }
    },
    Train = {
        {
            Name = "Body",
            Mesh = 114771976144046,
            Texture = 108918595428660,
            Size = Vector3.new(2.507, 3.569, 4),
            Offset = Vector3.new(0.005159, -0.01405, 0.001953)
        }
    },
    Yeti = {
        {
            Name = "Body",
            Mesh = 118109925508526,
            Texture = 89451742602170,
            Size = Vector3.new(3.229, 4, 3.163),
            Offset = Vector3.new(-0.001274, 0.01416, 0.01565)
        }
    }
}
local Looks: {[string]: {Color: Color3, Material: Enum.Material}} = {
    Walnut = {Color = Color3.fromRGB(98, 60, 38), Material = Enum.Material.Wood},
    DarkWood = {Color = Color3.fromRGB(62, 38, 25), Material = Enum.Material.Wood},
    Black = {Color = Color3.fromRGB(16, 16, 18), Material = Enum.Material.SmoothPlastic},
    Cork = {Color = Color3.fromRGB(176, 126, 80), Material = Enum.Material.Cardboard},
    Paper = {Color = Color3.fromRGB(244, 236, 214), Material = Enum.Material.SmoothPlastic},
    Iron = {Color = Color3.fromRGB(38, 36, 36), Material = Enum.Material.Metal},
    Pin = {Color = Color3.fromRGB(196, 44, 38), Material = Enum.Material.SmoothPlastic},
    Brass = {Color = Color3.fromRGB(180, 136, 70), Material = Enum.Material.Metal},
    Light = {Color = Color3.fromRGB(255, 70, 54), Material = Enum.Material.Neon}
}
local TelevisionFrame: CFrame = CFrame.new(4, 13.5, 25)
local BoardFrame: CFrame = CFrame.new(23.35, 12.7, -20.4) * CFrame.Angles(0, math.pi / 2, 0)
local Notes: {{Name: string, Meaning: string, Ink: Color3, Paper: Color3, Lean: number}} = {
    {
        Name = "finalUNC",
        Meaning = "What the words in your result mean",
        Ink = Color3.fromRGB(66, 40, 26),
        Paper = Color3.fromRGB(244, 236, 214),
        Lean = 0
    },
    {
        Name = "Working",
        Meaning = "Every check passed. Well done.",
        Ink = Color3.fromRGB(38, 116, 66),
        Paper = Color3.fromRGB(214, 234, 206),
        Lean = 2
    },
    {
        Name = "Partial",
        Meaning = "It works, but an edge case failed.",
        Ink = Color3.fromRGB(164, 98, 12),
        Paper = Color3.fromRGB(250, 226, 160),
        Lean = -2.5
    },
    {
        Name = "Broken",
        Meaning = "A core check failed. Do not rely on it.",
        Ink = Color3.fromRGB(172, 40, 40),
        Paper = Color3.fromRGB(248, 208, 196),
        Lean = 1.5
    },
    {
        Name = "Missing",
        Meaning = "This executor does not have it.",
        Ink = Color3.fromRGB(104, 66, 152),
        Paper = Color3.fromRGB(226, 214, 240),
        Lean = -1.5
    },
    {
        Name = "Skipped",
        Meaning = "Cannot run here, so it does not count.",
        Ink = Color3.fromRGB(72, 86, 108),
        Paper = Color3.fromRGB(216, 224, 234),
        Lean = 2.5
    }
}

local function Block(Parent: Instance, Name: string, Look: string, Size: Vector3, CF: CFrame): Part
    local Object: Part = Instance.new("Part")
    Object.Name = Name
    Object.Anchored = true
    Object.CanCollide = false
    Object.CanTouch = false
    Object.CanQuery = false
    Object.CastShadow = math.max(Size.X, Size.Y, Size.Z) > 4
    Object.TopSurface = Enum.SurfaceType.Smooth
    Object.BottomSurface = Enum.SurfaceType.Smooth
    Object.Color = Looks[Look].Color
    Object.Material = Looks[Look].Material
    Object.Size = Size
    Object.CFrame = CF
    Object.Parent = Parent

    return Object
end

local function BuildGlobe(Store: Instance): ()
    local Globe: Model = Instance.new("Model")
    Globe.Name = "Globe"
    for Index: number, v: Vector3 in {Vector3.new(0.7, 3, -1.65), Vector3.new(0.3, 2.5, -1.2)} do
        local Base: Part = Block(
            Globe,
            "Base",
            "Walnut",
            Vector3.new(v.X, v.Y, v.Y),
            CFrame.new(0, v.Z, 0) * CFrame.Angles(0, 0, math.pi / 2)
        )
        Base.Shape = Enum.PartType.Cylinder
        Base.Color = Index == 1 and Color3.fromRGB(128, 76, 44) or Color3.fromRGB(196, 146, 74)
    end

    local Ground: Part = Block(Globe, "Ground", "Paper", Vector3.new(2.5, 0.9, 2.5), CFrame.new(0, -0.75, 0))
    Ground.Color = Color3.fromRGB(240, 246, 255)
    local Dome: SpecialMesh = Instance.new("SpecialMesh")
    Dome.MeshType = Enum.MeshType.Sphere
    Dome.Parent = Ground

    for _, v: {any} in
        {
            {"House", 0.36, Vector3.new(0.25, 0.2, 0)},
            {"Pine1", 0.36, Vector3.new(-0.85, 0.2, 0.2)},
            {"Pine2", 0.28, Vector3.new(0.95, 0, 0.6)}
        }
    do
        local Piece: Model = Store:FindFirstChild(v[1]):Clone()
        Piece:ScaleTo(v[2])
        Piece:PivotTo(CFrame.new(v[3]))
        for _, Object: Instance in Piece:GetChildren() do
            Object.Parent = Globe
        end
    end

    local Glass: Part = Block(Globe, "Glass", "Paper", Vector3.new(3.1, 3.1, 3.1), CFrame.new(0, 0.42, 0))
    Glass.Shape = Enum.PartType.Ball
    Glass.Color = Color3.fromRGB(196, 224, 255)
    Glass.Transparency = 0.78
    Globe.WorldPivot = CFrame.identity
    Globe.Parent = Store
end

local function BuildProps(): number
    local Old: Instance? = ReplicatedStorage:FindFirstChild("TelevisionProps")
    if Old then
        Old:Destroy()
    end

    local Store: Folder = Instance.new("Folder")
    Store.Name = "TelevisionProps"

    local Count: number = 0
    for Name: string, Parts: {Asset} in Assets do
        local Model: Model = Instance.new("Model")
        Model.Name = Name
        for _, v: Asset in Parts do
            local Object: MeshPart = AssetService:CreateMeshPartAsync(
                Content.fromUri(`rbxassetid://{v.Mesh}`),
                {CollisionFidelity = Enum.CollisionFidelity.Box}
            )
            Object.Name = v.Name
            Object.TextureID = `rbxassetid://{v.Texture}`
            Object.Anchored = true
            Object.CanCollide = false
            Object.CanTouch = false
            Object.CanQuery = false
            Object.Size = v.Size
            Object.CFrame = CFrame.Angles(0, Name == "Sled" and 0.9 or 0, 0) * CFrame.new(v.Offset)
            Object.Parent = Model
            Count += 1
        end

        Model.WorldPivot = CFrame.identity
        Model.Parent = Store
    end

    BuildGlobe(Store)
    Store.Parent = ReplicatedStorage

    return Count
end

local function BuildTelevision(Root: Instance): ()
    local Set: Model = Instance.new("Model")
    Set.Name = "Television"

    local Screen: Part = Block(Set, "Screen", "Black", Vector3.new(18, 10, 0.1), TelevisionFrame)
    Screen.Reflectance = 0.04
    local Glow: SurfaceLight = Instance.new("SurfaceLight")
    Glow.Name = "Glow"
    Glow.Face = Enum.NormalId.Front
    Glow.Range = 24
    Glow.Angle = 110
    Glow.Brightness = 0.9
    Glow.Color = Color3.fromRGB(150, 164, 235)
    Glow.Shadows = false
    Glow.Parent = Screen

    Block(Set, "Case", "Black", Vector3.new(18.5, 10.5, 0.5), TelevisionFrame * CFrame.new(0, 0, 0.32))
    Block(Set, "Mount", "Black", Vector3.new(8, 5, 0.5), TelevisionFrame * CFrame.new(0, 0, 0.8))
    for _, Side: number in {-1, 1} do
        Block(Set, "Rail", "Walnut", Vector3.new(18.2, 0.8, 0.7), TelevisionFrame * CFrame.new(0, Side * 5.45, 0.1))
        Block(Set, "Rail", "Walnut", Vector3.new(0.8, 10.1, 0.7), TelevisionFrame * CFrame.new(Side * 9.45, 0, 0.1))
        Block(Set, "Lip", "DarkWood", Vector3.new(19.4, 0.22, 0.92), TelevisionFrame * CFrame.new(0, Side * 5.86, 0.1))
        Block(Set, "Lip", "DarkWood", Vector3.new(0.22, 11.5, 0.92), TelevisionFrame * CFrame.new(Side * 9.86, 0, 0.1))
        Block(Set, "Bead", "Brass", Vector3.new(18.1, 0.09, 0.12), TelevisionFrame * CFrame.new(0, Side * 5.03, -0.24))
        Block(Set, "Bead", "Brass", Vector3.new(0.09, 10.1, 0.12), TelevisionFrame * CFrame.new(Side * 9.03, 0, -0.24))
        for _, Height: number in {-1, 1} do
            local Corner: CFrame = TelevisionFrame * CFrame.new(Side * 9.46, Height * 5.46, 0.06)
            Block(Set, "Corner", "DarkWood", Vector3.new(1, 1, 0.84), Corner)
            Block(
                Set,
                "Rosette",
                "Brass",
                Vector3.new(0.34, 0.34, 0.1),
                Corner * CFrame.new(0, 0, -0.44) * CFrame.Angles(0, 0, math.pi / 4)
            )
        end
    end

    Block(Set, "Power", "Light", Vector3.new(0.1, 0.1, 0.06), TelevisionFrame * CFrame.new(-8.6, -5.45, -0.27))
    Set.PrimaryPart = Screen
    Set.Parent = Root
end

local function AddText(
    Parent: Instance,
    Y: number,
    Height: number,
    Size: number,
    Weight: Enum.FontWeight,
    Ink: Color3,
    Text: string
): ()
    local Label: TextLabel = Instance.new("TextLabel")
    Label.Position = UDim2.fromOffset(14, Y)
    Label.Size = UDim2.new(1, -28, 0, Height)
    Label.BackgroundTransparency = 1
    Label.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Weight)
    Label.TextSize = Size
    Label.TextColor3 = Ink
    Label.TextWrapped = true
    Label.Text = Text
    Label.Parent = Parent
end

local function BuildBoard(Root: Instance): ()
    local Board: Model = Instance.new("Model")
    Board.Name = "StatusBoard"

    Block(Board, "Cork", "Cork", Vector3.new(8.1, 2.9, 0.16), BoardFrame)
    for _, Side: number in {-1, 1} do
        Block(Board, "Rail", "Walnut", Vector3.new(8.6, 0.26, 0.34), BoardFrame * CFrame.new(0, Side * 1.5, 0))
        Block(Board, "Rail", "Walnut", Vector3.new(0.26, 2.9, 0.34), BoardFrame * CFrame.new(Side * 4.17, 0, 0))
        Block(Board, "Strap", "Iron", Vector3.new(0.24, 1.3, 0.12), BoardFrame * CFrame.new(Side * 3, 1.9, 0.2))
    end

    local Joke: SurfaceGui = Instance.new("SurfaceGui")
    Joke.Face = Enum.NormalId.Back
    Joke.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    Joke.PixelsPerStud = 100
    Joke.LightInfluence = 0.4
    Joke.MaxDistance = 24
    local Ink: Color3 = Color3.fromRGB(74, 44, 28)
    AddText(Joke, 74, 80, 78, Enum.FontWeight.ExtraBold, Ink, "Nothing to test here")
    AddText(Joke, 160, 50, 38, Enum.FontWeight.SemiBold, Ink, "This is the back of the board. The view is to your right.")
    Joke.Parent = Board:FindFirstChild("Cork")

    for Index: number, v in Notes do
        local Column: number, Row: number = (Index - 1) % 3, (Index - 1) // 3
        local Center: CFrame = BoardFrame
            * CFrame.new(2.68 - Column * 2.68, 0.72 - Row * 1.44, -0.1)
            * CFrame.Angles(0, 0, math.rad(v.Lean))
        local Note: Part = Block(Board, v.Name, "Paper", Vector3.new(2.5, 1.3, 0.03), Center)
        Note.Color = v.Paper

        local Gui: SurfaceGui = Instance.new("SurfaceGui")
        Gui.Face = Enum.NormalId.Front
        Gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
        Gui.PixelsPerStud = 100
        Gui.LightInfluence = 0.55
        Gui.MaxDistance = 38
        AddText(Gui, 12, 52, 54, Enum.FontWeight.ExtraBold, v.Ink, v.Name)
        AddText(Gui, 64, 60, 27, Enum.FontWeight.SemiBold, Color3.fromRGB(52, 44, 40), v.Meaning)
        Gui.Parent = Note

        local Pin: Part = Block(Board, "Pin", "Pin", Vector3.new(0.14, 0.14, 0.14), Center * CFrame.new(0, 0.58, -0.07))
        Pin.Shape = Enum.PartType.Ball
    end

    Board.Parent = Root
end

local Screens: Instance = workspace:FindFirstChild("Screens") or Instance.new("Folder")
Screens.Name = "Screens"
Screens:ClearAllChildren()
Screens.Parent = workspace

local Meshes: number = BuildProps()
BuildTelevision(Screens)
BuildBoard(Screens)

local Parts: number = 0
for _, v: Instance in Screens:GetDescendants() do
    Parts += v:IsA("BasePart") and 1 or 0
end

return `Screens: {Parts} parts, {Meshes} meshes for the news`