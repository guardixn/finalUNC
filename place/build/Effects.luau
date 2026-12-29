local AssetService: AssetService = game:GetService("AssetService")
local Lighting: Lighting = game:GetService("Lighting")
local SoundService: SoundService = game:GetService("SoundService")

type SnowLayer = {
    Name: string,
    Size: Vector3,
    Position: Vector3,
    Flake: number,
    Life: number,
    Rate: number,
    Fall: number
}
type Source = {
    Name: string,
    Id: number,
    Volume: number,
    Position: Vector3,
    Reach: number,
    Low: boolean?,
    Loop: boolean
}

local Sprites: {[string]: string} = {
    Flame = "rbxasset://textures/particles/fire_main.dds",
    Smoke = "rbxasset://textures/particles/smoke_main.dds",
    Glow = "rbxasset://textures/particles/explosion01_implosion_main.dds",
    Ray = "rbxasset://textures/particles/fire_alpha.dds"
}
local Meshes: {[string]: {Mesh: string, Texture: string}} = {
    Logs = {Mesh = "rbxassetid://108725350957379", Texture = "rbxassetid://124420193915662"},
    Ash = {Mesh = "rbxassetid://108227910425389", Texture = "rbxassetid://82750825674264"}
}
local Hearth: Vector3 = Vector3.new(-36, 5, 0)
local Chimney: Vector3 = Vector3.new(-38.2, 50.5, 0)
local ChandelierDrop: number = 5
local ChandelierSize: number = 3.1
local LeastShadow: number = 20
local AuroraRays: number = 46
local AuroraVeils: number = 14
local Dice: Random = Random.new(24)

local function Make(Class: string, Parent: Instance, Name: string, Properties: {[string]: any}): any
    local Object: any = Instance.new(Class)
    Object.Name = Name
    for Key: string, v: any in Properties do
        Object[Key] = v
    end
    Object.Parent = Parent

    return Object
end

local function Block(
    Parent: Instance,
    Name: string,
    Size: Vector3,
    Position: CFrame,
    Properties: {[string]: any}?
): BasePart
    local Object: BasePart = Make("Part", Parent, Name, {
        Anchored = true,
        CanCollide = false,
        CanTouch = false,
        CanQuery = false,
        CastShadow = false,
        Size = Size,
        CFrame = Position,
        Transparency = Properties and 0 or 1
    })

    for Key: string, v: any in Properties or {} do
        (Object :: any)[Key] = v
    end

    return Object
end

local function Shape(
    Parent: Instance,
    Name: string,
    Model: string,
    Size: Vector3,
    Position: CFrame,
    Shade: Color3?
): BasePart
    local Object: MeshPart = AssetService:CreateMeshPartAsync(Content.fromUri(Meshes[Model].Mesh))
    Object.Name = Name
    Object.TextureID = Meshes[Model].Texture
    Object.Anchored = true
    Object.CanCollide = false
    Object.CanTouch = false
    Object.CanQuery = false
    Object.CastShadow = false
    Object.Size = Size
    Object.CFrame = Position

    if Shade then
        Object.TextureID = ""
        Object.Material = Enum.Material.Slate
        Object.Color = Shade
    end
    Object.Parent = Parent

    return Object
end

local function Curve(...: number): NumberSequence
    local Points: {number} = {...}
    local Keys: {NumberSequenceKeypoint} = {}
    for Index = 1, #Points, 2 do
        table.insert(Keys, NumberSequenceKeypoint.new(Points[Index], Points[Index + 1]))
    end

    return NumberSequence.new(Keys)
end

local function Tint(...: any): ColorSequence
    local Points: {any} = {...}
    local Keys: {ColorSequenceKeypoint} = {}
    for Index = 1, #Points, 2 do
        table.insert(Keys, ColorSequenceKeypoint.new(Points[Index], Color3.fromHex(Points[Index + 1])))
    end

    return ColorSequence.new(Keys)
end

local function BuildSky(): ()
    for _, v: Instance in Lighting:GetChildren() do
        if v:IsA("Atmosphere") or v:IsA("Sky") or v:IsA("PostEffect") then
            v:Destroy()
        end
    end

    Lighting.LightingStyle = Enum.LightingStyle.Realistic
    Lighting.PrioritizeLightingQuality = true
    Lighting.GlobalShadows = true
    Lighting.ClockTime = 3
    Lighting.GeographicLatitude = -32
    Lighting.Brightness = 3
    Lighting.ExposureCompensation = 0.15
    Lighting.Ambient = Color3.fromRGB(54, 50, 63)
    Lighting.OutdoorAmbient = Color3.fromRGB(74, 95, 150)
    Lighting.EnvironmentDiffuseScale = 0.25
    Lighting.EnvironmentSpecularScale = 0.6
    Lighting.ShadowSoftness = 0.35

    Make("Sky", Lighting, "Sky", {
        StarCount = 5000,
        MoonAngularSize = 6
    })
    Make("Atmosphere", Lighting, "Atmosphere", {
        Density = 0.3,
        Offset = 0.05,
        Haze = 2.2,
        Glare = 0,
        Color = Color3.fromRGB(104, 128, 186),
        Decay = Color3.fromRGB(58, 76, 138)
    })
    Make("BloomEffect", Lighting, "Bloom", {
        Intensity = 0.5,
        Size = 30,
        Threshold = 1.2
    })
    Make("ColorCorrectionEffect", Lighting, "Grade", {
        Contrast = 0.1,
        Saturation = -0.12,
        TintColor = Color3.fromRGB(255, 251, 246)
    })
end

local function BuildFire(Root: Instance): ()
    local Fire: Folder = Make("Folder", Root, "Fire", {})
    local Home: CFrame = CFrame.new(Hearth)
    local Bed: BasePart = Block(Fire, "Bed", Vector3.new(2.2, 0.2, 4.2), Home * CFrame.new(0.2, 0.9, 0))
    local Core: BasePart = Block(Fire, "Core", Vector3.new(1.4, 0.2, 2.8), Home * CFrame.new(0.3, 1.2, 0))
    Shape(Fire, "Ash", "Ash", Vector3.new(4.6, 0.9, 6.2), Home * CFrame.new(-0.1, 0.4, 0), Color3.fromRGB(62, 55, 51))
    Shape(
        Fire,
        "Logs",
        "Logs",
        Vector3.new(3.7, 2.5, 3.9),
        Home * CFrame.new(-0.1, 1.35, 0) * CFrame.Angles(0, 0.35, 0)
    )

    for _ = 1, 40 do
        local Angle: number, Reach: number = Dice:NextNumber(0, math.pi * 2), math.sqrt(Dice:NextNumber())
        local X: number, Z: number = math.cos(Angle) * Reach * 1.9, math.sin(Angle) * Reach * 2.5
        local Turn: CFrame = CFrame.Angles(Dice:NextNumber(0, 6), Dice:NextNumber(0, 6), Dice:NextNumber(0, 6))
        local Size: Vector3 = Vector3.new(0.3, 0.18, 0.24) * Dice:NextNumber(0.6, 1.2)
        Block(Fire, "Coal", Size, Home * CFrame.new(X, 0.86 - Reach * 0.42, Z) * Turn, {
            Material = Enum.Material.Neon,
            Color = Color3.fromRGB(190, 66, 18)
        })
    end

    local Flame: {[string]: any} = {
        Texture = Sprites.Glow,
        LightInfluence = 0,
        LightEmission = 1,
        Brightness = 3,
        EmissionDirection = Enum.NormalId.Top,
        Shape = Enum.ParticleEmitterShape.Box,
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
        Acceleration = Vector3.new(-0.3, 2.2, 0),
        SpreadAngle = Vector2.new(7, 7)
    }

    local function Layer(Parent: Instance, Name: string, Properties: {[string]: any}): ParticleEmitter
        local Object: ParticleEmitter = Make("ParticleEmitter", Parent, Name, Flame)
        for Key: string, v: any in Properties do
            (Object :: any)[Key] = v
        end

        return Object
    end

    Layer(Bed, "Outer", {
        Color = Tint(0, "ff9a35", 0.4, "ff6a18", 0.8, "e03a0c", 1, "8a1c06"),
        Size = Curve(0, 1.2, 0.25, 1.9, 0.7, 1.2, 1, 0.2),
        Squash = Curve(0, 0.2, 0.3, 0.9, 1, 1.6),
        Transparency = Curve(0, 1, 0.15, 0.55, 0.6, 0.72, 1, 1),
        Lifetime = NumberRange.new(0.65, 1.2),
        Speed = NumberRange.new(3, 5),
        Rate = 40
    })
    Layer(Core, "Inner", {
        Color = Tint(0, "ffe9a8", 0.4, "ffb545", 1, "ff6a14"),
        Size = Curve(0, 0.7, 0.3, 1.2, 1, 0.1),
        Squash = Curve(0, 0.2, 0.3, 0.8, 1, 1.5),
        Transparency = Curve(0, 1, 0.2, 0.35, 0.6, 0.6, 1, 1),
        Lifetime = NumberRange.new(0.45, 0.85),
        Speed = NumberRange.new(2.6, 4),
        Rate = 32,
        ZOffset = 0.3
    })
    Layer(Bed, "Wisps", {
        Texture = Sprites.Flame,
        Color = Tint(0, "ffc870", 0.5, "ff7a22", 1, "a02a08"),
        Size = Curve(0, 1.3, 0.4, 2.1, 1, 0.8),
        Transparency = Curve(0, 1, 0.2, 0.55, 0.7, 0.75, 1, 1),
        Lifetime = NumberRange.new(0.5, 0.9),
        Speed = NumberRange.new(2.6, 4),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-80, 80),
        Rate = 12,
        ZOffset = 0.1
    })
    Layer(Bed, "Glow", {
        Color = Tint(0, "ff8a30", 1, "ff5a10"),
        Size = Curve(0, 4, 1, 5),
        Transparency = Curve(0, 1, 0.5, 0.82, 1, 1),
        Lifetime = NumberRange.new(0.8, 1.2),
        Speed = NumberRange.new(0.4, 0.8),
        Brightness = 1.4,
        Rate = 5
    })
    Layer(Bed, "Sparks", {
        Color = Tint(0, "ffe2a0", 0.5, "ffa040", 1, "ff4a10"),
        Size = Curve(0, 0.09, 0.7, 0.07, 1, 0),
        Transparency = Curve(0, 0, 0.8, 0, 1, 1),
        Lifetime = NumberRange.new(0.8, 1.9),
        Speed = NumberRange.new(3, 6.5),
        SpreadAngle = Vector2.new(22, 22),
        Acceleration = Vector3.new(-0.6, 1.2, 0),
        Drag = 0.8,
        Brightness = 6,
        Rate = 7
    })
    Layer(Bed, "Smoke", {
        Texture = Sprites.Smoke,
        Color = Tint(0, "6b5a4c", 1, "3a3634"),
        Size = Curve(0, 1.2, 1, 2.6),
        Transparency = Curve(0, 1, 0.4, 0.9, 1, 1),
        Lifetime = NumberRange.new(1.1, 1.6),
        Speed = NumberRange.new(3, 4),
        Acceleration = Vector3.new(-0.8, 1, 0),
        LightEmission = 0,
        LightInfluence = 0.6,
        Brightness = 1,
        Rate = 6
    })

    local Lamp: BasePart = Block(Fire, "Lamp", Vector3.new(0.2, 0.2, 0.2), Home * CFrame.new(4.2, 2.4, 0))
    Make("PointLight", Lamp, "FireLight", {
        Color = Color3.fromRGB(255, 158, 92),
        Brightness = 1.8,
        Range = 40,
        Shadows = true
    })

    local Fill: BasePart = Block(Fire, "Fill", Vector3.new(0.2, 0.2, 0.2), Home * CFrame.new(1.5, 3, 0))
    Make("PointLight", Fill, "FireFill", {
        Color = Color3.fromRGB(255, 148, 82),
        Brightness = 1,
        Range = 14,
        Shadows = false
    })

    local Top: BasePart = Block(Fire, "Chimney", Vector3.new(2, 0.4, 2), CFrame.new(Chimney))
    Make("ParticleEmitter", Top, "ChimneySmoke", {
        Texture = Sprites.Smoke,
        Color = Tint(0, "e6e8f2", 1, "aab4d4"),
        Size = Curve(0, 2, 0.4, 6, 1, 13),
        Transparency = Curve(0, 1, 0.08, 0.5, 0.5, 0.74, 1, 1),
        Lifetime = NumberRange.new(7, 10),
        Speed = NumberRange.new(3.5, 5),
        SpreadAngle = Vector2.new(6, 6),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-12, 12),
        Acceleration = Vector3.new(0, 0.7, 0),
        Drag = 0.35,
        WindAffectsDrag = true,
        LightInfluence = 0.5,
        LightEmission = 0.15,
        Rate = 3.5
    })
end

local function BuildChandelier(Root: Instance, Hook: Vector3, Range: number, Shadows: boolean): ()
    local Model: Model = Make("Model", Root, "Chandelier", {})
    local Center: CFrame = CFrame.new(Hook - Vector3.new(0, ChandelierDrop, 0))
    local Wood: {[string]: any} = {Material = Enum.Material.Wood, Color = Color3.fromRGB(84, 54, 34)}
    local Iron: {[string]: any} = {Material = Enum.Material.Metal, Color = Color3.fromRGB(40, 36, 34)}
    local Wax: {[string]: any} = {
        Material = Enum.Material.SmoothPlastic,
        Color = Color3.fromRGB(244, 226, 190),
        Shape = Enum.PartType.Cylinder
    }
    local Glow: {[string]: any} = {
        Material = Enum.Material.Neon,
        Color = Color3.fromRGB(255, 126, 44),
        Shape = Enum.PartType.Ball
    }

    for Index = 1, 14 do
        local Turn: CFrame = Center * CFrame.Angles(0, Index * math.pi / 7, 0)
        Block(Model, "Rim", Vector3.new(1.5, 0.42, 0.5), Turn * CFrame.new(0, 0, ChandelierSize), Wood)
        Block(Model, "Band", Vector3.new(1.6, 0.16, 0.08), Turn * CFrame.new(0, 0, ChandelierSize + 0.27), Iron)
    end

    for Index = 1, 2 do
        local Turn: CFrame = Center * CFrame.Angles(0, Index * math.pi / 2, 0)
        Block(Model, "Spoke", Vector3.new(ChandelierSize * 2, 0.26, 0.34), Turn * CFrame.new(0, 0.01 * Index, 0), Wood)
    end

    for Index = 1, 4 do
        local Turn: CFrame = Center * CFrame.Angles(0, Index * math.pi / 2, 0)
        local Foot: Vector3, Top: Vector3 =
            (Turn * CFrame.new(0, 0.2, ChandelierSize)).Position, Hook - Vector3.new(0, 1.1, 0)
        local Size: Vector3 = Vector3.new(0.09, 0.09, (Top - Foot).Magnitude)
        Block(Model, "Chain", Size, CFrame.lookAt((Top + Foot) / 2, Top), Iron)
    end
    Block(Model, "Chain", Vector3.new(0.14, 1.2, 0.14), CFrame.new(Hook - Vector3.new(0, 0.6, 0)), Iron)
    Block(Model, "Hub", Vector3.new(0.9, 0.6, 0.9), Center, Iron)

    for Index = 1, 8 do
        local Turn: CFrame = Center * CFrame.Angles(0, (Index + 0.5) * math.pi / 4, 0)
        local Seat: CFrame = Turn * CFrame.new(0, 0, ChandelierSize)
        local Up: CFrame = CFrame.Angles(0, 0, math.pi / 2)
        local Cup: BasePart =
            Block(Model, "Cup", Vector3.new(0.12, 0.62, 0.62), Seat * CFrame.new(0, 0.27, 0) * Up, Iron)
        Cup.Shape = Enum.PartType.Cylinder
        Block(Model, "Candle", Vector3.new(0.7, 0.32, 0.32), Seat * CFrame.new(0, 0.66, 0) * Up, Wax)
        Block(Model, "Bulb", Vector3.new(0.3, 0.3, 0.3), Seat * CFrame.new(0, 1.16, 0), Glow)
    end

    local Lamp: BasePart = Block(Model, "Lamp", Vector3.new(0.2, 0.2, 0.2), Center * CFrame.new(0, -0.6, 0))
    Make("PointLight", Lamp, "WarmLight", {
        Color = Color3.fromRGB(255, 190, 126),
        Brightness = 0.75,
        Range = Range,
        Shadows = Shadows
    })
end

local function BuildPendant(Root: Instance, Hook: Vector3, Drop: number, Brightness: number, Range: number): ()
    local Model: Model = Make("Model", Root, "Pendant", {})
    local Center: CFrame = CFrame.new(Hook - Vector3.new(0, Drop, 0))
    local Iron: {[string]: any} = {Material = Enum.Material.Metal, Color = Color3.fromRGB(44, 39, 36)}
    local Upright: CFrame = CFrame.Angles(0, 0, math.pi / 2)

    Block(Model, "Cord", Vector3.new(0.08, Drop - 1, 0.08), CFrame.new(Hook - Vector3.new(0, (Drop - 1) / 2, 0)), Iron)
    for Index: number, v: Vector2 in
        {Vector2.new(0.45, 1.12), Vector2.new(0.95, 0.96), Vector2.new(1.4, 0.8), Vector2.new(1.1, -0.62)}
    do
        local Disc: CFrame = Center * CFrame.new(0, v.Y, 0) * Upright
        Block(Model, "Disc", Vector3.new(0.18, v.X, v.X), Disc, Iron).Shape = Enum.PartType.Cylinder
        local Turn: CFrame = Center * CFrame.Angles(0, Index * math.pi / 2, 0)
        Block(Model, "Bar", Vector3.new(0.08, 1.4, 0.08), Turn * CFrame.new(0.42, 0.08, 0), Iron)
    end

    local Bulb: BasePart = Block(Model, "Bulb", Vector3.new(0.52, 0.8, 0.52), Center * CFrame.new(0, 0.05, 0), {
        Material = Enum.Material.Neon,
        Color = Color3.fromRGB(255, 126, 44)
    })
    Make("SpecialMesh", Bulb, "Round", {MeshType = Enum.MeshType.Sphere})
    Make("PointLight", Bulb, "WarmLight", {
        Color = Color3.fromRGB(255, 180, 112),
        Brightness = Brightness,
        Range = Range,
        Shadows = false
    })
end

local function BuildLamps(Root: Instance): ()
    local Lamps: Folder = Make("Folder", Root, "Lamps", {})
    BuildChandelier(Lamps, Vector3.new(-10, 22, 0), 34, true)
    BuildChandelier(Lamps, Vector3.new(10, 22, 0), 27, false)
    BuildPendant(Lamps, Vector3.new(32, 33.6, -11), 8.6, 0.8, 22)
    BuildPendant(Lamps, Vector3.new(32, 33.6, 11), 8.6, 0.6, 20)

    local Tilt: CFrame = CFrame.Angles(math.rad(28), 0, 0)
    local Pane: BasePart = Block(Lamps, "Moonlight", Vector3.new(35, 4, 0.2), CFrame.new(3.5, 17, -25.1) * Tilt)
    Make("SurfaceLight", Pane, "ColdLight", {
        Face = Enum.NormalId.Back,
        Angle = 70,
        Color = Color3.fromRGB(120, 156, 255),
        Brightness = 0.8,
        Range = 24,
        Shadows = false
    })
end

local function BuildContact(Root: Instance): ()
    local Shadows: Folder = Make("Folder", Root, "Contact", {})
    local Spots: {[any]: {Vector3}} = {Tree = {Vector3.new(-6, 4, -28), Vector3.new(14, 4, -8)}}

    for _, v: Instance in workspace.Furniture:GetDescendants() do
        if v.Name ~= "Solid" or not v:IsA("BasePart") then
            continue
        end

        local Half: Vector3 = v.ExtentsSize / 2
        local Low: Vector3, High: Vector3 = v.Position - Half, v.Position + Half
        local Key: Instance = v.Parent:IsA("Model") and v.Parent or v
        if Spots[Key] then
            Low, High = Low:Min(Spots[Key][1]), High:Max(Spots[Key][2])
        end
        Spots[Key] = {Low, High}
    end

    for _, v: {Vector3} in Spots do
        local Size: Vector3, Middle: Vector3 = v[2] - v[1], (v[1] + v[2]) / 2
        if Size.X * Size.Z < LeastShadow then
            continue
        end

        local Spread: Vector3 = Vector3.new(Size.X * 1.5 + 2, 0.02, Size.Z * 1.5 + 2)
        local Sheet: BasePart = Block(Shadows, "Shadow", Spread, CFrame.new(Middle.X, v[1].Y + 0.05, Middle.Z))
        Make("Decal", Sheet, "Soft", {
            Face = Enum.NormalId.Top,
            Texture = Sprites.Glow,
            Color3 = Color3.new(),
            Transparency = 0.1
        })
    end
end

local function BuildSnow(Root: Instance): ()
    local Snow: Folder = Make("Folder", Root, "Snow", {})
    local Layers: {SnowLayer} = {
        {
            Name = "Near",
            Size = Vector3.new(120, 26, 16),
            Position = Vector3.new(8, 15, -55),
            Flake = 0.3,
            Life = 6,
            Rate = 64,
            Fall = 7
        },
        {
            Name = "Middle",
            Size = Vector3.new(170, 40, 50),
            Position = Vector3.new(6, 22, -95),
            Flake = 0.44,
            Life = 7,
            Rate = 46,
            Fall = 7.5
        },
        {
            Name = "Far",
            Size = Vector3.new(280, 70, 90),
            Position = Vector3.new(0, 36, -180),
            Flake = 0.9,
            Life = 8,
            Rate = 25,
            Fall = 8
        },
        {
            Name = "Back",
            Size = Vector3.new(100, 20, 18),
            Position = Vector3.new(0, 13, 56),
            Flake = 0.26,
            Life = 5,
            Rate = 14,
            Fall = 7
        },
        {
            Name = "West",
            Size = Vector3.new(16, 22, 40),
            Position = Vector3.new(-78, 32, 0),
            Flake = 0.26,
            Life = 3,
            Rate = 9,
            Fall = 7
        },
        {
            Name = "East",
            Size = Vector3.new(16, 22, 40),
            Position = Vector3.new(78, 32, 0),
            Flake = 0.26,
            Life = 3,
            Rate = 9,
            Fall = 7
        }
    }

    for _, v: SnowLayer in Layers do
        local Volume: BasePart = Block(Snow, v.Name, v.Size, CFrame.new(v.Position))
        Make("ParticleEmitter", Volume, "Flakes", {
            Texture = Sprites.Glow,
            Color = Tint(0, "eef4ff", 1, "dfe9ff"),
            Size = NumberSequence.new({
                NumberSequenceKeypoint.new(0, v.Flake, v.Flake * 0.5),
                NumberSequenceKeypoint.new(1, v.Flake, v.Flake * 0.5)
            }),
            Transparency = Curve(0, 1, 0.12, 0.1, 0.85, 0.1, 1, 1),
            Shape = Enum.ParticleEmitterShape.Box,
            ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
            EmissionDirection = Enum.NormalId.Bottom,
            Lifetime = NumberRange.new(v.Life * 0.8, v.Life),
            Speed = NumberRange.new(2, 4),
            SpreadAngle = Vector2.new(25, 25),
            Acceleration = Vector3.new(0, -v.Fall, 0),
            Drag = 2.4,
            WindAffectsDrag = true,
            LightEmission = 0.5,
            LightInfluence = 0.1,
            Brightness = 2,
            Rate = v.Rate
        })
    end
end

local function BuildMist(Root: Instance): ()
    local Mist: BasePart = Block(Root, "Mist", Vector3.new(420, 6, 150), CFrame.new(0, 7, -215))
    Make("ParticleEmitter", Mist, "Fog", {
        Texture = Sprites.Smoke,
        Color = Tint(0, "8fa4d8", 1, "8fa4d8"),
        Size = Curve(0, 46, 1, 70),
        Transparency = Curve(0, 1, 0.3, 0.93, 0.7, 0.93, 1, 1),
        Shape = Enum.ParticleEmitterShape.Box,
        ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
        Lifetime = NumberRange.new(18, 26),
        Speed = NumberRange.new(0.2, 0.6),
        Rotation = NumberRange.new(0, 360),
        RotSpeed = NumberRange.new(-2, 2),
        LightInfluence = 0.3,
        Drag = 0.3,
        WindAffectsDrag = true,
        Rate = 1
    })
end

local function BuildAurora(Root: Instance): ()
    local Aurora: BasePart = Block(Root, "Aurora", Vector3.new(1, 1, 1), CFrame.new(0, 300, 0))

    local function Ray(Name: string, Share: number, Lift: number, Height: number, Properties: {[string]: any}): ()
        local Angle: number = math.rad(-8 + 196 * Share)
        local Reach: number = 930 + math.sin(Share * 17) * 70
        local Base: number = math.sin(Share * 8) * 34 + math.noise(Share * 6, 1.5) * 40
        local Side: Vector3 = Vector3.new(math.cos(Angle), 0, -math.sin(Angle)) * Reach
        local Foot: Attachment =
            Make("Attachment", Aurora, "Foot", {Position = Side + Vector3.new(0, Base + Lift, 0)})
        local Head: Attachment =
            Make("Attachment", Aurora, "Head", {Position = Side + Vector3.new(0, Base + Lift + Height, 0)})
        local Object: Beam = Make("Beam", Aurora, Name, {
            Attachment0 = Foot,
            Attachment1 = Head,
            TextureMode = Enum.TextureMode.Stretch,
            TextureLength = 1,
            TextureSpeed = 0,
            FaceCamera = true,
            LightEmission = 0.8,
            LightInfluence = 0,
            Segments = 1
        })

        for Key: string, v: any in Properties do
            (Object :: any)[Key] = v
        end
    end

    for Index = 1, AuroraRays do
        local Share: number = (Index - 0.5 + Dice:NextNumber(-0.4, 0.4)) / AuroraRays
        local Fade: number = Dice:NextNumber(0.62, 0.86)
        Ray("Ray", Share, 0, Dice:NextNumber(150, 330), {
            Texture = Sprites.Ray,
            Color = Tint(0, "22ff55", 1, "6a50ff"),
            Transparency = NumberSequence.new(Fade, 1),
            Width0 = Dice:NextNumber(46, 105),
            Width1 = Dice:NextNumber(80, 145),
            Brightness = 1.6
        })
    end

    for Index = 1, AuroraVeils do
        Ray("Veil", (Index - 0.5) / AuroraVeils, -80, 300, {
            Texture = Sprites.Glow,
            Color = Tint(0, "18ff48", 1, "38d0a0"),
            Transparency = NumberSequence.new(0.25, 0.6),
            Width0 = 500,
            Width1 = 500,
            ZOffset = -300,
            Brightness = 1.2
        })
    end
end

local function BuildDust(Root: Instance): ()
    local Volumes: {BasePart} = {
        Block(Root, "WindowDust", Vector3.new(44, 12, 10), CFrame.new(8, 12, -18)),
        Block(Root, "HearthDust", Vector3.new(16, 9, 18), CFrame.new(-23, 9, 0))
    }

    for _, Volume: BasePart in Volumes do
        Make("ParticleEmitter", Volume, "Dust", {
            Texture = Sprites.Glow,
            Color = Tint(0, "ffe6c2", 1, "ffe6c2"),
            Size = NumberSequence.new(0.045, 0.02),
            Transparency = Curve(0, 1, 0.3, 0.35, 0.7, 0.35, 1, 1),
            Shape = Enum.ParticleEmitterShape.Box,
            ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
            Lifetime = NumberRange.new(7, 11),
            Speed = NumberRange.new(0.05, 0.25),
            SpreadAngle = Vector2.new(180, 180),
            LightInfluence = 1,
            Brightness = 2,
            Rate = 3
        })
    end
end

local function BuildSound(Root: Instance): ()
    SoundService.DefaultListenerLocation = Enum.ListenerLocation.Camera

    local Sound: Folder = Make("Folder", Root, "Sound", {})
    local Sources: {Source} = {
        {
            Name = "FireCrackle",
            Id = 9112780462,
            Volume = 0.32,
            Position = Hearth + Vector3.new(2, 2, 0),
            Reach = 70,
            Loop = true
        },
        {
            Name = "WindFront",
            Id = 9113286969,
            Volume = 0.16,
            Position = Vector3.new(10, 14, -34),
            Reach = 110,
            Low = true,
            Loop = true
        },
        {
            Name = "WindRoof",
            Id = 9114057128,
            Volume = 0.07,
            Position = Vector3.new(0, 44, 10),
            Reach = 110,
            Low = true,
            Loop = true
        },
        {
            Name = "Creak1",
            Id = 9114496277,
            Volume = 0.1,
            Position = Vector3.new(-10, 24, 8),
            Reach = 80,
            Loop = false
        },
        {
            Name = "Creak2",
            Id = 9114493937,
            Volume = 0.1,
            Position = Vector3.new(30, 16, -8),
            Reach = 80,
            Loop = false
        },
        {
            Name = "Creak3",
            Id = 9114494715,
            Volume = 0.1,
            Position = Vector3.new(-26, 4, 18),
            Reach = 80,
            Loop = false
        }
    }

    for _, v: Source in Sources do
        local Speaker: BasePart = Block(Sound, v.Name, Vector3.new(0.2, 0.2, 0.2), CFrame.new(v.Position))
        local Player: AudioPlayer = Make("AudioPlayer", Speaker, "Player", {
            Asset = `rbxassetid://{v.Id}`,
            Looping = v.Loop,
            Volume = v.Volume
        })
        local Emitter: AudioEmitter = Make("AudioEmitter", Speaker, "Emitter", {})
        Emitter:SetDistanceAttenuation({[0] = 1, [v.Reach * 0.15] = 0.9, [v.Reach * 0.5] = 0.4, [v.Reach] = 0})
        local Last: Instance = Player

        if v.Low then
            local Filter: AudioFilter = Make("AudioFilter", Speaker, "Walls", {
                FilterType = Enum.AudioFilterType.Lowpass12dB,
                Frequency = 700
            })
            Make("Wire", Speaker, "ToWalls", {SourceInstance = Last, TargetInstance = Filter})
            Last = Filter
        end

        Make("Wire", Speaker, "ToEmitter", {SourceInstance = Last, TargetInstance = Emitter})
    end
end

local Effects: Instance = workspace:FindFirstChild("Effects") or Make("Folder", workspace, "Effects", {})
Effects:ClearAllChildren()
BuildSky()
local Steps: {(Root: Instance) -> ()} =
    {BuildFire, BuildLamps, BuildContact, BuildSnow, BuildMist, BuildAurora, BuildDust, BuildSound}

for _, Build: (Root: Instance) -> () in Steps do
    Build(Effects)
    task.wait()
end

local Lights: number, Parts: number = 0, 0
for _, v: Instance in Effects:GetDescendants() do
    Lights += v:IsA("Light") and 1 or 0
    Parts += v:IsA("BasePart") and 1 or 0
end

return `Effects: {Parts} parts, {Lights} lights`