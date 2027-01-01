--!strict
local TweenService: TweenService = game:GetService("TweenService")

local News = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("News"))

type Channel = {
    Speech: AudioTextToSpeech,
    Line: News.Line?,
    Ready: boolean,
    Started: boolean
}
export type Voice = {
    Channels: {Channel},
    Level: AudioFader,
    Left: number,
    Theme: AudioPlayer,
    Alert: AudioPlayer,
    Sting: AudioPlayer,
    Blocked: number,
    LastShot: News.Shot?,
    Silent: boolean
}

local Ahead: number = 8
local Shortest: number = 3
local RetryTime: number = 45
local JingleTime: number = 1.5
local FadeTime: number = 0.8
local ThemeId: number = 1835869724
local AlertId: number = 9046701002
local StingVolume: number = 0.2
local Stings: {[string]: number} = {
    Facts = 1839997666,
    Tech = 1848281810,
    Sports = 1837584269,
    Lost = 9040233162,
    Letters = 9038469951,
    Kitchen = 9041915227,
    Mystery = 1840661960,
    Guests = 1840661843,
    Weather = 9042216786
}

local Voice = {}

local function Connect(Source: Instance, Target: Instance): ()
    local Wire: Wire = Instance.new("Wire")
    Wire.SourceInstance = Source
    Wire.TargetInstance = Target
    Wire.Parent = Source
end

local function AddJingle(Parent: Instance, Level: AudioFader, Id: number, Volume: number): AudioPlayer
    local Player: AudioPlayer = Instance.new("AudioPlayer")
    Player.Asset = `rbxassetid://{Id}`
    Player.Volume = Volume
    Player.Parent = Parent
    Connect(Player, Level)

    return Player
end

local function AddChannel(Parent: Instance, Level: AudioFader, Name: string): Channel
    local Speech: AudioTextToSpeech = Instance.new("AudioTextToSpeech")
    Speech.Name = Name
    Speech.AutoLocalize = false
    Speech.Volume = 0.6
    Speech.Parent = Parent
    Connect(Speech, Level)

    return {Speech = Speech, Line = nil, Ready = false, Started = false}
end

function Voice.New(Speaker: BasePart): Voice
    local Emitter: AudioEmitter = Instance.new("AudioEmitter")
    Emitter:SetDistanceAttenuation({[0] = 1, [12] = 0.8, [24] = 0.5, [34] = 0})
    Emitter.Parent = Speaker

    local Level: AudioFader = Instance.new("AudioFader")
    Level.Volume = 0
    Level.Parent = Speaker
    Connect(Level, Emitter)

    return {
        Channels = {AddChannel(Speaker, Level, "Voice1"), AddChannel(Speaker, Level, "Voice2")},
        Theme = AddJingle(Speaker, Level, ThemeId, 0.22),
        Alert = AddJingle(Speaker, Level, AlertId, 0.2),
        Sting = AddJingle(Speaker, Level, Stings.Facts, StingVolume),
        Level = Level,
        Left = 0,
        Blocked = 0,
        LastShot = nil,
        Silent = true
    }
end

local function Find(Self: Voice, Line: News.Line?): Channel?
    if not Line then
        return nil
    end

    return Self.Channels[1].Line == Line and Self.Channels[1]
        or Self.Channels[2].Line == Line and Self.Channels[2]
        or nil
end

local function Free(Channel: Channel): ()
    Channel.Speech:Pause()
    Channel.Line, Channel.Ready, Channel.Started = nil, false, false
end

local function Load(Self: Voice, Line: News.Line, Keep: News.Line?): ()
    if os.clock() < Self.Blocked then
        return
    end

    local First: Channel = Self.Channels[1]
    local Channel: Channel = Keep and First.Line == Keep and Self.Channels[2] or First
    Free(Channel)
    Channel.Line = Line
    Channel.Speech.Text = Line.Text
    Channel.Speech.VoiceId = News.Cast[Line.Speaker].Voice
    Channel.Speech.Pitch = News.Cast[Line.Speaker].Pitch or 0
    Channel.Speech.Speed = News.Cast[Line.Speaker].Speed or 1
    Channel.Speech.TimePosition = 0

    task.spawn(function()
        local Success: boolean, Result: Enum.AssetFetchStatus = pcall(Channel.Speech.LoadAsync, Channel.Speech)
        if Channel.Line ~= Line then
            return
        end

        if not Success or Result ~= Enum.AssetFetchStatus.Success then
            Self.Blocked = os.clock() + RetryTime
            return
        end

        Channel.Speech.PlaybackSpeed = math.clamp(Channel.Speech.TimeLength / (Line.Length + 0.4), 1, 1.12)
        Channel.Ready = true
    end)
end

local function Silence(Self: Voice): ()
    if Self.Silent then
        return
    end

    Self.Silent = true
    Self.Theme:Stop()
    Self.Alert:Stop()
    Self.Sting:Stop()
    for _, v: Channel in Self.Channels do
        Free(v)
    end
end

local function Fade(Self: Voice, Volume: number): ()
    TweenService:Create(Self.Level, TweenInfo.new(FadeTime), {Volume = Volume}):Play()
end

local function GetLines(Shot: News.Shot, Following: News.Shot, Elapsed: number): (News.Line?, News.Line?, number)
    local Current: News.Line?, Next: News.Line?, Wait: number = nil, nil, math.huge
    for _, v: News.Line in Shot.Lines do
        if Elapsed >= v.Start and Elapsed < v.Start + v.Length + 0.6 then
            Current = v
        elseif v.Start > Elapsed and v.Start - Elapsed < Wait then
            Next, Wait = v, v.Start - Elapsed
        end
    end

    local First: News.Line? = Following.Lines[1]
    if not Next and First then
        return Current, First, Shot.Length - Elapsed + First.Start
    end

    return Current, Next, Wait
end

local function Speak(Channel: Channel, Late: number): ()
    local Speech: AudioTextToSpeech = Channel.Speech
    Channel.Started = true
    Speech.TimePosition = Late > 0.6 and math.min(Late, Speech.TimeLength - 0.1) or 0
    Speech:Play()
end

local function PlayJingle(Self: Voice, Shot: News.Shot): ()
    local Player: AudioPlayer? = Shot.Kind == "Intro" and (Stings[Shot.Show] and Self.Sting or Self.Theme)
        or Shot.Story and Shot.Story.Breaking and Self.Alert
        or nil
    if Player then
        Player.TimePosition = 0
        Player:Play()
    end
end

local function LoadSting(Self: Voice, Following: News.Shot): ()
    local Id: number? = Following.Kind == "Intro" and Stings[Following.Show] or nil
    local Asset: string = `rbxassetid://{Id or 0}`
    if Id and Self.Sting.Asset ~= Asset and not Self.Sting.IsPlaying then
        Self.Sting.Asset = Asset
    end
end

function Voice.Update(Self: Voice, Shot: News.Shot, Following: News.Shot, Elapsed: number, Heard: boolean): ()
    if not Heard then
        if Self.Left == 0 then
            Self.Left = os.clock()
            Fade(Self, 0)
        elseif os.clock() - Self.Left > FadeTime then
            Silence(Self)
        end

        return
    end

    if Self.Left > 0 or Self.Silent then
        Self.Left = 0
        Fade(Self, 1)
    end

    Self.Silent = false

    local Line: News.Line?, Next: News.Line?, Wait: number = GetLines(Shot, Following, Elapsed)
    for _, v: Channel in Self.Channels do
        if v.Started and v.Line ~= Line then
            Free(v)
        end
    end

    local Active: Channel? = Find(Self, Line)
    if Line and not Active and Line.Start + Line.Length - Elapsed > Shortest then
        Load(Self, Line, Next)
    elseif Next and Wait < Ahead and not Find(Self, Next) then
        Load(Self, Next, Line)
    end

    if Line and Active and Active.Ready and not Active.Started then
        Speak(Active, Elapsed - Line.Start)
    end

    LoadSting(Self, Following)
    if Self.LastShot ~= Shot and Elapsed < JingleTime then
        Self.LastShot = Shot
        PlayJingle(Self, Shot)
    end
end

function Voice.GetProgress(Self: Voice, Line: News.Line): number?
    local Active: Channel? = Find(Self, Line)
    if not Active or not Active.Started or Active.Speech.TimeLength == 0 then
        return nil
    end

    return Active.Speech.TimePosition / Active.Speech.TimeLength
end

return Voice