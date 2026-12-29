--!strict
local Kit = require(script.Parent.Kit)
local Lamps = require(script.Parent.Lamps)
local Types = require(script.Parent.Types)
local Wind = require(script.Parent.Parent.Weather:WaitForChild("Wind"))

type Drift = {
    Part: BasePart,
    Home: Vector3
}

local GustRate: number = 130
local Dips: {Vector3} = {Vector3.new(11, 1.6, 0.45), Vector3.new(21, 4.6, 0.82), Vector3.new(33, 1.4, 0.35)}
local Snow: Color3 = Color3.fromRGB(214, 226, 248)
local WindId: number = 9113203961
local DriftSpots: {number} = {-12, -8.6, -3.8, 0.2, 4.4, 8.4, 12.2, 16.6, 20.4, 24.6, 28.4, 32}

local Storm = {}

local function AddGusts(Stage: Types.Stage): {ParticleEmitter}
    local Gusts: {ParticleEmitter} = {}
    for Index = 1, 2 do
        local Source: Part = Kit.Dot(Stage.Folder)
        Source.Size = Vector3.new(12, 17, 8 + Index * 10)
        Source.CFrame = CFrame.new(-38 - Index * 14, 13, -36 - Index * 14)
        Gusts[Index] = Kit.Emitter(Source, {
            Color = ColorSequence.new(Color3.fromRGB(236, 242, 255)),
            Size = NumberSequence.new(0.34 + Index * 0.16),
            Squash = NumberSequence.new(-1.7),
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.15, 0.2),
                NumberSequenceKeypoint.new(0.85, 0.2),
                NumberSequenceKeypoint.new(1, 1)
            }),
            Shape = Enum.ParticleEmitterShape.Box,
            ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
            EmissionDirection = Enum.NormalId.Right,
            Orientation = Enum.ParticleOrientation.VelocityParallel,
            Lifetime = NumberRange.new(1.4, 2),
            Speed = NumberRange.new(56, 78),
            SpreadAngle = Vector2.new(5, 5),
            Acceleration = Vector3.new(0, -7, 0),
            LightEmission = 0.5,
            LightInfluence = 0.2,
            Brightness = 1.6,
            Rate = 0,
            Enabled = true
        })
    end

    return Gusts
end

local function AddDrifts(Stage: Types.Stage): {Drift}
    local Drifts: {Drift} = {}
    for Index: number, X: number in DriftSpots do
        local Size: Vector3 = Vector3.new(Stage.Dice:NextNumber(4, 5.6), Stage.Dice:NextNumber(1.6, 2.8), 1.1)
        local Part: Part = Kit.Block(Stage.Folder, Size, Snow, Enum.Material.Snow)
        Kit.Make(Instance.new("SpecialMesh"), Part, {MeshType = Enum.MeshType.Sphere})
        Drifts[Index] = {Part = Part, Home = Vector3.new(X, 6.1, -28.6)}
    end

    return Drifts
end

local function GetDip(Elapsed: number): number
    local Dip: number = 0
    for _, v: Vector3 in Dips do
        Dip = math.max(Dip, Kit.Swell(Elapsed, v.X, v.X + v.Y, 0.7) * v.Z)
    end

    return Dip
end

function Storm.New(Stage: Types.Stage): Types.Act
    local Gusts: {ParticleEmitter}, Drifts: {Drift} = AddGusts(Stage), AddDrifts(Stage)
    local Voice: Part = Kit.Dot(Stage.Folder)
    Voice.CFrame = CFrame.new(10, 13, -30)

    local Howl: Kit.Speaker, Turn: number = Kit.Speaker(Voice, WindId, 1, 120, true), 0
    Lamps.Load()

    return {
        Draw = function(Elapsed: number)
            local Power: number = Kit.Swell(Elapsed, 0, Stage.Length - 0.5, 7)
            local Gust: number = 0.75 + math.noise(Elapsed * 0.5, 4) * 0.6
            Lamps.Dim(1 - GetDip(Elapsed))
            Turn = Turn % 6 + 1
            if Turn % 2 == 0 then
                Lamps.Swing(Power * Gust * 0.05, Power * Gust * 0.075, Elapsed * 1.5)
            end

            if Turn > 1 then
                return
            end

            Wind.SetStorm(Power * Gust)
            Kit.Fade(Howl, Power * Gust)
            for _, v: ParticleEmitter in Gusts do
                v.Rate = math.round(GustRate * Power * Gust * Stage.Share)
            end

            local Rise: number = Kit.Swell(Elapsed, 4, Stage.Length - 0.5, 12)
            for Index: number, v: Drift in Drifts do
                v.Part.CFrame = CFrame.new(v.Home - Vector3.new(0, (1 - Rise) * v.Part.Size.Y * 0.62, 0))
                    * CFrame.Angles(0, 0, math.sin(Index * 4) * 0.12)
            end
        end,
        Stop = function()
            Wind.SetStorm(0)
            Lamps.Restore()
        end
    }
end

return Storm