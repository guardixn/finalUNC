--!strict
local Bulbs = require(script.Parent.Parent.Christmas:WaitForChild("Bulbs"))
local Kit = require(script.Parent.Kit)
local Lamps = require(script.Parent.Lamps)
local Pendulum = require(script.Parent.Parent.Details:WaitForChild("Pendulum"))
local Snowmen = require(script.Parent.Parent.Surprises:WaitForChild("Snowmen"))
local Types = require(script.Parent.Types)

type Swinger = {
    Parts: {BasePart},
    Homes: {CFrame},
    Phases: {number},
    Places: {CFrame}
}
type Spot = {
    Part: BasePart,
    Beam: Beam,
    Center: Vector3,
    Width: number,
    Depth: number,
    Phase: number
}
type Hopper = {
    Part: BasePart,
    Home: CFrame
}

local SongId: number = 9039449649
local SongStart: number = 4
local SongVolume: number = 0.13
local SongPlace: CFrame = CFrame.new(4, 12, -18)
local SongFade: {[number]: number} = {[0] = 1, [12] = 0.42, [20] = 0.2, [35] = 0.09, [60] = 0}
local MostDrift: number = 1.5
local BeatsPerSecond: number = 76 / 60
local FirstBeat: number = 0.679
local StockingTop: number = 12.8
local Sway: number = 0.17
local SpotCount: number = 18
local Flat: CFrame = CFrame.Angles(math.pi / 2, 0, 0)
local SpotColors: {Color3} = {
    Color3.fromRGB(255, 176, 84),
    Color3.fromRGB(255, 92, 76),
    Color3.fromRGB(104, 226, 130),
    Color3.fromRGB(110, 160, 255)
}

local Dance = {}

local function NewMusic(Stage: Types.Stage): AudioPlayer
    local Box: Part = Kit.Dot(Stage.Folder)
    local Emitter: AudioEmitter = Kit.Make(Instance.new("AudioEmitter"), Box, {})
    local Music: AudioPlayer =
        Kit.Make(Instance.new("AudioPlayer"), Box, {Asset = `rbxassetid://{SongId}`, Volume = 0})
    Emitter:SetDistanceAttenuation(SongFade)
    Kit.Make(Instance.new("Wire"), Box, {SourceInstance = Music, TargetInstance = Emitter})
    Box.CFrame = SongPlace

    return Music
end

local function Follow(Music: AudioPlayer, Position: number, Power: number): number
    if not Music.IsReady then
        return Position
    end

    if not Music.IsPlaying or math.abs(Music.TimePosition - Position) > MostDrift then
        Music.TimePosition = Position
        Music:Play()
    end

    Music.Volume = SongVolume * Power

    return Music.TimePosition
end

local function GetStockings(): Swinger
    local Swinger: Swinger = {Parts = {}, Homes = {}, Phases = {}, Places = {}}
    for _, v: Instance in workspace:WaitForChild("Christmas"):WaitForChild("Stockings"):GetDescendants() do
        if v:IsA("BasePart") and math.max(v.Size.X, v.Size.Y, v.Size.Z) < 3 and v.Position.Y < StockingTop then
            table.insert(Swinger.Parts, v)
            table.insert(Swinger.Homes, v.CFrame)
            table.insert(Swinger.Phases, math.round(v.Position.Z / 2.5) % 2 * math.pi)
        end
    end

    return Swinger
end

local function GetCenter(Index: number): Vector3
    if Index % 6 == 0 then
        return Vector3.new(31, 16.12, Index * 2 - 20)
    end

    local Side: number, Deep: number = Index * 0.618 % 1, Index * 0.755 % 1

    return Vector3.new(-9 + Side * 33, 4.16 + Index * 0.004, -11 + Deep * 20)
end

local function NewSpots(Stage: Types.Stage): {Spot}
    local Spots: {Spot} = {}
    for Index = 1, SpotCount do
        local Part: Part, Half: number = Kit.Dot(Stage.Folder), Stage.Dice:NextNumber(2.2, 3.8)
        local Beam: Beam, Foot: Attachment, Head: Attachment = Kit.Beam(Part, {
            Texture = Kit.Glow,
            FaceCamera = false,
            Width0 = Half * 2,
            Width1 = Half * 2,
            Color = ColorSequence.new(SpotColors[Index % #SpotColors + 1]),
            Transparency = NumberSequence.new(0.1),
            Brightness = 0
        })
        Foot.CFrame = CFrame.new(-Half, 0, 0) * Flat
        Head.CFrame = CFrame.new(Half, 0, 0) * Flat
        Spots[Index] = {
            Part = Part,
            Beam = Beam,
            Center = GetCenter(Index),
            Width = Stage.Dice:NextNumber(3, 6),
            Depth = Stage.Dice:NextNumber(3, 6),
            Phase = Index * 1.7
        }
    end

    return Spots
end

local function Glide(Spots: {Spot}, Beat: number, Power: number): ()
    for _, v: Spot in Spots do
        local Turn: number = Beat * math.pi / 4 + v.Phase
        v.Part.CFrame = CFrame.new(v.Center + Vector3.new(math.sin(Turn) * v.Width, 0, math.cos(Turn) * v.Depth))
        v.Beam.Brightness = Power * (0.75 + math.sin(Beat * math.pi + v.Phase) * 0.25)
    end
end

local function Swing(Swinger: Swinger, Beat: number, Power: number): ()
    for Index: number, v: CFrame in Swinger.Homes do
        local Pin: CFrame = CFrame.new(v.X, StockingTop, v.Z)
        local Turn: CFrame = CFrame.Angles(math.sin(Beat * math.pi + Swinger.Phases[Index]) * Sway * Power, 0, 0)
        Swinger.Places[Index] = Pin * Turn * Pin:Inverse() * v
    end

    workspace:BulkMoveTo(Swinger.Parts, Swinger.Places, Enum.BulkMoveMode.FireCFrameChanged)
end

local function Hop(Hoppers: {Hopper}, Beat: number, Power: number): ()
    for Index: number, v: Hopper in Hoppers do
        local Jump: number = math.abs(math.sin((Beat + Index * 0.5) * math.pi)) * 0.9 * Power
        local Turn: CFrame =
            CFrame.Angles(0, math.sin(Beat * math.pi / 2) * 0.5 * Power, math.sin(Beat * math.pi) * 0.1 * Power)
        v.Part.CFrame = v.Home * CFrame.new(0, Jump, 0) * Turn
    end
end

function Dance.New(Stage: Types.Stage): Types.Act
    local Socks: Swinger, Hoppers: {Hopper}, Turn: number = GetStockings(), {}, 0
    local Music: AudioPlayer, Spots: {Spot} = NewMusic(Stage), NewSpots(Stage)
    for Index: number, v: BasePart in Snowmen.Take() do
        Hoppers[Index] = {Part = v, Home = v.CFrame}
    end

    Lamps.Load()

    return {
        Draw = function(Elapsed: number)
            local Power: number = Kit.Swell(Elapsed, 0.5, Stage.Length - 0.5, 4)
            local Position: number = Follow(Music, Elapsed + SongStart, Power)
            local Beat: number = (Position - FirstBeat) * BeatsPerSecond
            Turn = Turn % 2 + 1
            Bulbs.Dance(Power, Beat)
            Pendulum.Dance(Power, Beat)
            if Turn == 1 then
                Swing(Socks, Beat, Power)
                Hop(Hoppers, Beat, Power)
                Glide(Spots, Beat, Power)
                return
            end

            Lamps.Dim(1 + (math.sin(Beat * math.pi) * 0.2 - 0.12) * Power)
            Lamps.Swing(Power * 0.05, Power * 0.05, Beat * math.pi / 1.5)
        end,
        Stop = function()
            Music:Stop()
            Bulbs.Dance(0, 0)
            Pendulum.Dance(0, 0)
            Lamps.Restore()
            Swing(Socks, 0, 0)
            Hop(Hoppers, 0, 0)
            Snowmen.Release()
        end
    }
end

return Dance