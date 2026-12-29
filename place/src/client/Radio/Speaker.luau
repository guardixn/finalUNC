--!strict
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Make = require(script.Parent.Parent.Core.Make)
local Stations = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stations"))

export type Speaker = {
    Level: AudioFader,
    Music: AudioPlayer,
    Noise: AudioPlayer,
    Host: AudioTextToSpeech,
    Playing: Stations.Item?,
    Spoken: Stations.Item?,
    Blocked: number
}

local Loudness: number = 0.08
local HostVolume: number = 2
local NoiseVolume: number = 0.5
local Fade: {[number]: number} = {[0] = 1, [5] = 0.8, [12] = 0.42, [20] = 0.2, [35] = 0.09, [60] = 0}
local Static: number = 9118026602
local RetryTime: number = 45
local LateStart: number = 3
local MostDrift: number = 2.5

local Speaker = {HearDistance = 60}

local function Connect(Source: Instance, Target: Instance): ()
    Make(Instance.new("Wire"), Source, {SourceInstance = Source, TargetInstance = Target})
end

function Speaker.New(Body: BasePart): Speaker
    local Emitter: AudioEmitter = Make(Instance.new("AudioEmitter"), Body, {})
    local Level: AudioFader = Make(Instance.new("AudioFader"), Body, {Volume = Loudness})
    local Result: Speaker = {
        Level = Level,
        Music = Make(Instance.new("AudioPlayer"), Body, {Volume = 0}),
        Noise = Make(Instance.new("AudioPlayer"), Body, {Volume = NoiseVolume, Asset = `rbxassetid://{Static}`}),
        Host = Make(Instance.new("AudioTextToSpeech"), Body, {AutoLocalize = false, Volume = HostVolume}),
        Playing = nil,
        Spoken = nil,
        Blocked = 0
    }

    Emitter:SetDistanceAttenuation(Fade)
    Connect(Level, Emitter)
    Connect(Result.Music, Level)
    Connect(Result.Noise, Level)
    Connect(Result.Host, Level)

    return Result
end

function Speaker.SetLevel(Self: Speaker, Share: number): ()
    local Volume: number = Loudness * Share
    if Self.Level.Volume ~= Volume then
        Self.Level.Volume = Volume
    end
end

function Speaker.Stop(Self: Speaker): ()
    if not Self.Playing then
        return
    end

    Self.Music:Stop()
    Self.Host:Pause()
    Self.Playing = nil
end

function Speaker.Tune(Self: Speaker): ()
    Speaker.Stop(Self)
    Self.Noise.TimePosition = 0
    Self.Noise:Play()
end

local function Speak(Self: Speaker, Item: Stations.Item, Voice: string): ()
    if os.clock() < Self.Blocked then
        return
    end

    Self.Spoken = Item
    Self.Host.Text = Item.Talk or ""
    Self.Host.VoiceId = Voice
    task.spawn(function()
        local Success: boolean, Result: Enum.AssetFetchStatus = pcall(Self.Host.LoadAsync, Self.Host)
        if not Success or Result ~= Enum.AssetFetchStatus.Success then
            Self.Blocked = os.clock() + RetryTime
            return
        end

        if Self.Playing == Item then
            Self.Host.TimePosition = 0
            Self.Host:Play()
        end
    end)
end

local function Follow(Music: AudioPlayer, Song: Stations.Song, Item: Stations.Item, Elapsed: number): ()
    if not Music.IsReady then
        return
    end

    if not Music.IsPlaying or math.abs(Music.TimePosition - Elapsed) > MostDrift then
        Music.TimePosition = math.min(Elapsed, Music.TimeLength - 0.2)
    end

    if not Music.IsPlaying then
        Music:Play()
    end

    local Volume: number = Song.Volume * math.clamp(math.min(Elapsed / 2, (Item.Length - Elapsed) / 3), 0, 1)
    if Music.Volume ~= Volume then
        Music.Volume = Volume
    end
end

function Speaker.Play(Self: Speaker, Item: Stations.Item, Elapsed: number, Voice: string): ()
    local Song: Stations.Song? = Item.Song
    if Self.Playing ~= Item then
        Speaker.Stop(Self)
        Self.Playing = Item
        if Song then
            Self.Music.Asset = `rbxassetid://{Song.Id}`
        elseif Elapsed < LateStart and Self.Spoken ~= Item then
            Speak(Self, Item, Voice)
        end
    end

    if Song then
        Follow(Self.Music, Song, Item, Elapsed)
    end
end

return Speaker