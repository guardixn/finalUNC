--!strict
local Kit = require(script.Parent.Kit)
local Types = require(script.Parent.Types)

type Rider = {
    Part: BasePart,
    Lag: number,
    Side: number,
    Phase: number
}
type Drop = {
    Parts: {BasePart},
    Offsets: {CFrame},
    Puff: ParticleEmitter,
    Emitter: BasePart,
    Landed: boolean
}

local Route: {Vector3} = {
    Vector3.new(-560, 190, -330),
    Vector3.new(-390, 214, -420),
    Vector3.new(-205, 220, -452),
    Vector3.new(-20, 232, -440),
    Vector3.new(140, 150, -340),
    Vector3.new(136, 64, -210),
    Vector3.new(74, 33, -146),
    Vector3.new(-24, 36, -128),
    Vector3.new(-128, 84, -180),
    Vector3.new(-290, 190, -330),
    Vector3.new(-430, 300, -430)
}
local DropTime: number = 25.6
local FallTime: number = 9.5
local Target: Vector2 = Vector2.new(15, -59)
local Red: Color3, Gold: Color3 = Color3.fromRGB(186, 38, 44), Color3.fromRGB(240, 186, 84)
local Nose: Color3 = Color3.fromRGB(255, 60, 46)
local NoseLag: number = -41.8
local BellsId: number, ShimmerId: number = 9114826222, 1841209502

local Sleigh = {}

local function NewTeam(Stage: Types.Stage): {Rider}
    local Team: {Rider} = {
        {Part = Kit.Mesh(Stage.Folder, "Sleigh", 17), Lag = 0, Side = 0, Phase = 0}
    }
    for Index = 0, 3 do
        table.insert(Team, {
            Part = Kit.Mesh(Stage.Folder, "Deer", 14),
            Lag = -(22 + Index // 2 * 14),
            Side = Index % 2 * 8.4 - 4.2,
            Phase = Index * 1.3
        })
    end

    table.insert(Team, {
        Part = Kit.Block(Stage.Folder, Vector3.one * 1.3, Nose, Enum.Material.Neon, Enum.PartType.Ball),
        Lag = NoseLag,
        Side = 4.2,
        Phase = 3.9
    })

    return Team
end

local function NewDrop(Stage: Types.Stage): Drop
    local Folder: Folder = Stage.Folder
    local Drop: Drop = {
        Parts = {},
        Offsets = {},
        Emitter = Kit.Dot(Folder),
        Puff = nil :: any,
        Landed = false
    }

    local function Add(Part: BasePart, Offset: CFrame): ()
        table.insert(Drop.Parts, Part)
        table.insert(Drop.Offsets, Offset)
    end

    Add(Kit.Block(Folder, Vector3.new(3, 2.6, 3), Red), CFrame.new(0, 1.3, 0))
    Add(Kit.Block(Folder, Vector3.new(3.06, 2.64, 0.6), Gold), CFrame.new(0, 1.3, 0))
    Add(Kit.Block(Folder, Vector3.new(0.6, 2.64, 3.06), Gold), CFrame.new(0, 1.3, 0))
    Add(Kit.Block(Folder, Vector3.new(1.1, 1.1, 1.1), Gold, nil, Enum.PartType.Ball), CFrame.new(0, 2.9, 0))
    Add(Kit.Mesh(Folder, "Umbrella", 6), CFrame.new(0, 8.4, 0))
    local Lamp: Attachment = Kit.Make(Instance.new("Attachment"), Drop.Parts[1], {Position = Vector3.new(0, 3.4, 5)})
    Kit.Make(Instance.new("PointLight"), Lamp, {
        Color = Color3.fromRGB(255, 206, 140),
        Range = 18,
        Brightness = 3,
        Shadows = false
    })
    Drop.Puff = Kit.Emitter(Drop.Emitter, {
        Texture = Kit.Smoke,
        Color = ColorSequence.new(Color3.fromRGB(230, 238, 255)),
        Size = NumberSequence.new(1.6, 4),
        Transparency = NumberSequence.new(0.4, 1),
        Lifetime = NumberRange.new(0.8, 1.6),
        Speed = NumberRange.new(4, 9),
        SpreadAngle = Vector2.new(80, 80),
        Drag = 3,
        LightEmission = 0.2,
        LightInfluence = 0.5
    })

    return Drop
end

local function AddTrail(Body: BasePart, Share: number): ParticleEmitter
    return Kit.Emitter(Body, {
        Color = ColorSequence.new(Color3.fromRGB(255, 214, 120), Color3.fromRGB(255, 140, 50)),
        Size = NumberSequence.new(1.5, 0),
        Transparency = NumberSequence.new(0.1, 1),
        Lifetime = NumberRange.new(1.6, 3.2),
        Speed = NumberRange.new(0.5, 3),
        SpreadAngle = Vector2.new(180, 180),
        Rate = 40 * Share,
        Brightness = 1.6,
        Enabled = true
    })
end

local function AddLights(Body: BasePart): ()
    for _, Side: number in {-1, 1} do
        local Lamp: Attachment =
            Kit.Make(Instance.new("Attachment"), Body, {Position = Vector3.new(Side * 13, 7, -14)})
        Kit.Make(Instance.new("PointLight"), Lamp, {
            Color = Color3.fromRGB(255, 220, 180),
            Range = 46,
            Brightness = 2.6,
            Shadows = false
        })
    end
end

local function MoveTeam(Team: {Rider}, Elapsed: number, Length: number): CFrame
    local Pace: number = 1 / Length
    local First: CFrame = Kit.Away
    for Index: number, v: Rider in Team do
        local Share: number = Elapsed * Pace - v.Lag / 1750
        local Point: Vector3, Next: Vector3 = Kit.Curve(Route, Share), Kit.Curve(Route, Share + 0.012)
        local Later: Vector3 = Kit.Curve(Route, Share + 0.04)
        local Way: Vector3 = (Next - Point).Unit
        local Lean: number = math.clamp(Way:Cross((Later - Next).Unit).Y * 5, -0.5, 0.5)
        local Gallop: number = math.sin(Elapsed * 7 + v.Phase)
        local Place: CFrame = CFrame.lookAlong(Point, Way) * CFrame.Angles(0, 0, Lean)
        if Index == 1 then
            First = Place
            Gallop *= 0.2
        end

        local Lift: number = v.Lag == NoseLag and 2.2 or 0
        v.Part.CFrame = Place * CFrame.new(v.Side, Gallop * 0.8 + Lift, 0) * CFrame.Angles(Gallop * 0.1, 0, 0)
    end

    return First
end

local function Fall(Drop: Drop, From: Vector3, To: Vector3, Elapsed: number, Length: number): ()
    local Age: number = Elapsed - DropTime
    local Share: number = math.clamp(Age / FallTime, 0, 1)
    local Point: Vector3 = From:Lerp(To, Share) + Vector3.new(0, math.max(1 - Share * 7, 0) * -3, 0)
    local Swing: number = math.sin(Age * 2) * 0.22 * (1 - Share)
    local Size: number = 1 - Kit.Ease((Elapsed - Length + 1.4) / 1)
    local Place: CFrame = CFrame.new(Point) * CFrame.Angles(Swing * 0.6, Age * 0.35, Swing)
    if Size < 1 then
        Place *= CFrame.new(0, (Size - 1) * 5, 0)
    end

    for Index: number, v: BasePart in Drop.Parts do
        local Offset: CFrame = Drop.Offsets[Index]
        if Index == #Drop.Parts and Share == 1 then
            local Tip: number = Kit.Ease((Age - FallTime) / 1.2)
            Offset = CFrame.new(Tip * 4.6, 8.4 - Tip * 5.6, 0) * CFrame.Angles(0, 0, -Tip * 1.9)
        end

        v.CFrame = Place * Offset
    end

    if Share == 1 and not Drop.Landed then
        Drop.Landed = true
        Drop.Emitter.CFrame = CFrame.new(To)
        Drop.Puff:Emit(18)
    end
end

function Sleigh.New(Stage: Types.Stage): Types.Act
    local Team: {Rider} = NewTeam(Stage)
    Kit.Rest()

    local Drop: Drop, Trail: ParticleEmitter = NewDrop(Stage), AddTrail(Team[1].Part, Stage.Share)
    AddLights(Team[1].Part)
    local Bells: Kit.Speaker = Kit.Speaker(Team[1].Part, BellsId, 1.1, 700, true)
    local Shimmer: Kit.Speaker = Kit.Speaker(Drop.Emitter, ShimmerId, 0.5, 260, false)
    local From: Vector3, To: Vector3 = Vector3.zero, Kit.GetGround(Target.X, Target.Y)
    local Length: number = Stage.Length - 3

    return {
        Draw = function(Elapsed: number)
            local Place: CFrame = MoveTeam(Team, Elapsed, Length)
            Kit.Fade(Bells, Kit.Swell(Elapsed, 0, Length, 5))
            Trail.Enabled = Elapsed < Length - 3
            if Elapsed < DropTime then
                return
            end

            if From == Vector3.zero then
                From = MoveTeam(Team, DropTime, Length).Position
                Drop.Emitter.CFrame = Place
                Kit.Play(Shimmer)
            end

            Fall(Drop, From, To, Elapsed, Stage.Length)
        end
    }
end

return Sleigh