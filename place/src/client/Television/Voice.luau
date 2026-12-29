type Channel = {
    Speech: AudioTextToSpeech,
    Key: string,
    Ready: boolean,
    Started: boolean
}

local Ahead: number = 8
local Shortest: number = 3
local RetryTime: number = 45
local Theme: number = 1835869724
local Alert: number = 9046701002

local Voice = {}

local function Connect(Source: Instance, Target: Instance): ()
    local Wire: Wire = Instance.new("Wire")
    Wire.SourceInstance = Source
    Wire.TargetInstance = Target
    Wire.Parent = Source
end

local function AddJingle(Parent: Instance, Emitter: AudioEmitter, Id: number, Volume: number): AudioPlayer
    local Player: AudioPlayer = Instance.new("AudioPlayer")
    Player.Asset = `rbxassetid://{Id}`
    Player.Volume = Volume
    Player.Parent = Parent
    Connect(Player, Emitter)

    return Player
end

function Voice.new(Speaker: BasePart, News: any): any
    local Emitter: AudioEmitter = Instance.new("AudioEmitter")
    Emitter:SetDistanceAttenuation({[0] = 1, [9] = 0.85, [20] = 0.42, [32] = 0.1, [42] = 0})
    Emitter.Parent = Speaker
    local ThemePlayer: AudioPlayer, AlertPlayer: AudioPlayer =
        AddJingle(Speaker, Emitter, Theme, 0.22), AddJingle(Speaker, Emitter, Alert, 0.2)

    local Channels: {Channel} = {}
    for Index = 1, 2 do
        local Speech: AudioTextToSpeech = Instance.new("AudioTextToSpeech")
        Speech.Name = `Voice{Index}`
        Speech.AutoLocalize = false
        Speech.Volume = 0.6
        Speech.Parent = Speaker
        Connect(Speech, Emitter)
        Channels[Index] = {Speech = Speech, Key = "", Ready = false, Started = false}
    end

    local Blocked: number = 0
    local LastJingle: number = 0

    local function Load(Key: string, Line: any, Keep: string): ()
        if os.clock() < Blocked then
            return
        end

        local Free: Channel = Channels[1].Key == Keep and Channels[2] or Channels[1]
        Free.Speech:Pause()
        Free.Key, Free.Ready, Free.Started = Key, false, false
        Free.Speech.Text = Line.Text
        Free.Speech.VoiceId = News.Cast[Line.Speaker].Voice
        Free.Speech.TimePosition = 0

        task.spawn(function()
            local Success: boolean, Result: any = pcall(Free.Speech.LoadAsync, Free.Speech)
            if Free.Key ~= Key then
                return
            end

            if not Success or Result ~= Enum.AssetFetchStatus.Success then
                Blocked = os.clock() + RetryTime

                return
            end

            Free.Speech.PlaybackSpeed = math.clamp(Free.Speech.TimeLength / (Line.Length + 0.4), 1, 1.12)
            Free.Ready = true
        end)
    end

    local function Find(Key: string): Channel?
        return Channels[1].Key == Key and Channels[1] or Channels[2].Key == Key and Channels[2] or nil
    end

    local function Silence(): ()
        ThemePlayer:Stop()
        AlertPlayer:Stop()
        for _, v: Channel in Channels do
            v.Speech:Pause()
            v.Key, v.Ready, v.Started = "", false, false
        end
    end

    local function Update(Shot: any, Following: any, Elapsed: number, Heard: boolean): ()
        if not Heard then
            Silence()

            return
        end

        local Current: string, Line: any = "", nil
        local NextKey: string, NextLine: any, Wait: number = "", nil, math.huge
        for Index: number, v: any in Shot.Lines do
            if Elapsed >= v.Start and Elapsed < v.Start + v.Length + 0.6 then
                Current, Line = `{Shot.Start} {Index}`, v
            elseif v.Start > Elapsed and v.Start - Elapsed < Wait then
                NextKey, NextLine, Wait = `{Shot.Start} {Index}`, v, v.Start - Elapsed
            end
        end

        if not NextLine and Following.Lines[1] then
            NextKey, NextLine, Wait =
                `{Following.Start} 1`, Following.Lines[1], Shot.Length - Elapsed + Following.Lines[1].Start
        end

        for _, v: Channel in Channels do
            if v.Started and v.Key ~= Current then
                v.Speech:Pause()
                v.Started, v.Ready, v.Key = false, false, ""
            end
        end

        if Line and not Find(Current) and Line.Start + Line.Length - Elapsed > Shortest then
            Load(Current, Line, NextKey)
        elseif NextLine and Wait < Ahead and not Find(NextKey) then
            Load(NextKey, NextLine, Current)
        end

        local Active: Channel? = Line and Find(Current)
        if Active and Active.Ready and not Active.Started then
            local Late: number = Elapsed - Line.Start
            Active.Started = true
            Active.Speech.TimePosition = Late > 0.6 and math.min(Late, Active.Speech.TimeLength - 0.1) or 0
            Active.Speech:Play()
        end

        if Shot.Start ~= LastJingle and Elapsed < 1.5 then
            LastJingle = Shot.Start
            if Shot.Kind == "Intro" then
                ThemePlayer.TimePosition = 0
                ThemePlayer:Play()
            elseif Shot.Kind == "Story" and News.Stories[Shot.Index].Breaking then
                AlertPlayer.TimePosition = 0
                AlertPlayer:Play()
            end
        end
    end

    local function GetProgress(Shot: any, Index: number): number?
        local Active: Channel? = Find(`{Shot.Start} {Index}`)
        if not Active or not Active.Started or Active.Speech.TimeLength == 0 then
            return nil
        end

        return Active.Speech.TimePosition / Active.Speech.TimeLength
    end

    return {
        Update = Update,
        GetProgress = GetProgress
    }
end

return Voice