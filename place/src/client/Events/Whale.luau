--!strict
local Kit = require(script.Parent.Kit)
local Sky = require(script.Parent.Parent.Weather:WaitForChild("Aurora"))
local Types = require(script.Parent.Types)

type Rib = {
    Beam: Beam,
    Foot: Attachment,
    Head: Attachment,
    Share: number,
    Top: number,
    Low: number
}

local Count: number = 48
local Reach: number = 330
local Span: number = 0.66
local Tall: number = 0.094
local FromSide: number, ToSide: number = 0.86, -1.36
local SprayStart: number, SprayEnd: number = 22, 27
local Colors: {Color3} =
    {Color3.fromRGB(150, 255, 230), Color3.fromRGB(70, 150, 255), Color3.fromRGB(170, 110, 255)}
local SongId: number = 9042734312

local Whale = {}

local function GetShape(Share: number): (number, number)
    if Share > 0.9 then
        local Fluke: number = (Share - 0.9) / 0.1

        return 0.1 + Fluke * 0.72, 0.12 + math.sin(Fluke * math.pi) * 0.1
    end

    local Body: number = math.max(math.sin(math.min(Share / 0.94, 1) ^ 0.58 * math.pi), 0)

    return Body ^ 0.6 * 0.56 + 0.06, Body ^ 0.7 * 0.72 + 0.08
end

local function NewRibs(Home: Part): {Rib}
    local Ribs: {Rib} = {}
    for Index = 1, Count do
        local Share: number = (Index - 0.5) / Count
        local Top: number, Low: number = GetShape(Share)
        local Width: number = Span * Reach / Count * 1.9
        local Beam: Beam, Foot: Attachment, Head: Attachment = Kit.Beam(Home, {
            Texture = Kit.Ray,
            Color = ColorSequence.new(Colors[1]:Lerp(Colors[2], Share), Colors[2]:Lerp(Colors[3], Share)),
            Width0 = Width,
            Width1 = Width,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.96),
                NumberSequenceKeypoint.new(0.16, 0.52),
                NumberSequenceKeypoint.new(0.6, 0.68),
                NumberSequenceKeypoint.new(0.88, 0.45),
                NumberSequenceKeypoint.new(1, 0.97)
            }),
            Segments = 8,
            Brightness = 0
        })
        Ribs[Index] = {Beam = Beam, Foot = Foot, Head = Head, Share = Share, Top = Top, Low = Low}
    end

    return Ribs
end

local function Bend(Rib: Rib, Elapsed: number, Power: number): ()
    local Side: number = (Rib.Share - 0.5) * Span
    local Wave: number = math.sin(Elapsed * 1.1 - Rib.Share * 4.6) * 0.034 * (0.12 + Rib.Share * Rib.Share)
    Rib.Foot.Position = Kit.GetSky(Side, Wave - Rib.Low * Tall, Reach)
    Rib.Head.Position = Kit.GetSky(Side, Wave + Rib.Top * Tall, Reach)
    Rib.Beam.Brightness = Power * (1.5 + math.sin(Elapsed * 1.7 + Rib.Share * 9) * 0.4)
end

local function AddFin(Home: Part): Beam
    local Fin: Beam, Foot: Attachment, Head: Attachment = Kit.Beam(Home, {
        Texture = Kit.Ray,
        Color = ColorSequence.new(Colors[2], Colors[1]),
        Width0 = 15,
        Width1 = 4,
        Transparency = NumberSequence.new(0.3, 0.75),
        Segments = 4,
        Brightness = 0,
        ZOffset = 8
    })
    Foot.Position = Kit.GetSky(-Span * 0.2, -Tall * 0.42, Reach - 2)
    Head.Position = Kit.GetSky(-Span * 0.05, -Tall * 1.25, Reach - 2)

    return Fin
end

local function AddEye(Home: Part): Beam
    local Eye: Beam, Foot: Attachment, Head: Attachment = Kit.Beam(Home, {
        Texture = Kit.Glow,
        Width0 = 5.6,
        Width1 = 5.6,
        Transparency = NumberSequence.new(0),
        Brightness = 0,
        ZOffset = 20
    })
    Foot.Position = Kit.GetSky(-Span * 0.38, -0.012, Reach - 3)
    Head.Position = Kit.GetSky(-Span * 0.38, 0.004, Reach - 3)

    return Eye
end

local function AddSpray(Home: Part, Share: number): ParticleEmitter
    local Nose: Attachment = Kit.Make(Instance.new("Attachment"), Home, {
        Position = Kit.GetSky(-Span * 0.26, Tall * 0.66, Reach)
    })

    return Kit.Emitter(Nose, {
        Color = ColorSequence.new(Colors[1], Colors[3]),
        Size = NumberSequence.new(4.4, 1),
        Transparency = NumberSequence.new(0.35, 1),
        Lifetime = NumberRange.new(2.2, 3.4),
        Speed = NumberRange.new(16, 25),
        SpreadAngle = Vector2.new(20, 20),
        Acceleration = Vector3.new(0, -9, 0),
        Brightness = 3,
        Rate = 34 * Share
    })
end

function Whale.New(Stage: Types.Stage): Types.Act
    local Home: Part = Kit.Dot(Stage.Folder)
    Home.CFrame = CFrame.identity
    local Ribs: {Rib} = NewRibs(Home)
    Kit.Rest()

    local Fin: Beam = AddFin(Home)
    local Eye: Beam, Spray: ParticleEmitter, Turn: number = AddEye(Home), AddSpray(Home, Stage.Share), 0
    local Voice: Part = Kit.Dot(Stage.Folder)
    Voice.CFrame = CFrame.new(10, 40, -90)
    local Song: Kit.Speaker = Kit.Speaker(Voice, SongId, 0.32, 220, true)

    return {
        Draw = function(Elapsed: number)
            local Share: number = Elapsed / Stage.Length
            local Power: number = Kit.Swell(Elapsed, 0.5, Stage.Length - 0.5, 6)
            local Side: number = FromSide + (ToSide - FromSide) * Share
            local Lift: number = 0.27 + math.sin(Elapsed * 0.22) * 0.05
            Home.CFrame = CFrame.Angles(0, -Side, 0) * CFrame.Angles(Lift, 0, 0)
            Turn = Turn % 3 + 1
            for Index = Turn, Count, 3 do
                Bend(Ribs[Index], Elapsed, Power)
            end

            Spray.Enabled = Elapsed > SprayStart and Elapsed < SprayEnd
            Eye.Brightness, Fin.Brightness = Power * 5, Power * 1.8
            if Turn == 1 then
                Sky.SetPower(Power * 0.35)
                Kit.Fade(Song, Power)
            end
        end,
        Stop = function()
            Sky.SetPower(0)
        end
    }
end

return Whale