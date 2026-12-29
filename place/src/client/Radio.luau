local Players: Players = game:GetService("Players")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService: TweenService = game:GetService("TweenService")

local Stations = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stations"))

type Context = {
    OnUpdate: (Function: (DeltaTime: number, Time: number) -> ()) -> (),
    Folder: (Name: string) -> Instance
}

local Static: number = 9118026602
local Click: number = 9120089181
local StaticTime: number = 0.9
local ReadDistance: number = 26
local HearDistance: number = 46
local RetryTime: number = 45
local Levels: {{Name: string, Volume: number}} = {
    {Name = "Quiet", Volume = 0.45},
    {Name = "Normal", Volume = 1},
    {Name = "Loud", Volume = 1.7},
    {Name = "Off", Volume = 0}
}

local Radio = {}

local function Make(ClassName: string, Parent: Instance?, Properties: {[string]: any}): any
    local Object: any = Instance.new(ClassName)
    for Name: string, Value: any in Properties do
        Object[Name] = Value
    end

    Object.Parent = Parent

    return Object
end

local function AddPlayer(Speaker: BasePart, Target: Instance, Id: number?, Volume: number): AudioPlayer
    local Player: AudioPlayer = Make("AudioPlayer", Speaker, {Volume = Volume})
    if Id then
        Player.Asset = `rbxassetid://{Id}`
    end

    Make("Wire", Player, {SourceInstance = Player, TargetInstance = Target})

    return Player
end

local function AddPrompt(
    Parent: BasePart,
    Name: string,
    Key: Enum.KeyCode,
    Pad: Enum.KeyCode,
    Offset: number
): ProximityPrompt
    return Make("ProximityPrompt", Parent, {
        Name = Name,
        ObjectText = "Radio",
        KeyboardKeyCode = Key,
        GamepadKeyCode = Pad,
        HoldDuration = 0,
        MaxActivationDistance = 9,
        RequiresLineOfSight = false,
        UIOffset = Vector2.new(0, Offset)
    })
end

local function BuildPanel(Body: BasePart): (BillboardGui, TextLabel, TextLabel)
    local Gui: BillboardGui = Make("BillboardGui", nil, {
        Name = "Radio",
        Adornee = Body,
        Size = UDim2.new(5.6, 0, 1.7, 0),
        StudsOffsetWorldSpace = Vector3.new(0, 3.1, 0),
        MaxDistance = ReadDistance,
        LightInfluence = 0,
        ResetOnSpawn = false
    })
    local Card: Frame = Make("Frame", Gui, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(36, 24, 16),
        BackgroundTransparency = 0.18,
        BorderSizePixel = 0
    })
    Make("UICorner", Card, {CornerRadius = UDim.new(0.14, 0)})
    Make("UIStroke", Card, {Color = Color3.fromRGB(208, 156, 84), Thickness = 2})

    local function Line(Top: number, Height: number, Color: Color3, Weight: Enum.FontWeight): TextLabel
        return Make("TextLabel", Card, {
            Position = UDim2.fromScale(0.05, Top),
            Size = UDim2.fromScale(0.9, Height),
            BackgroundTransparency = 1,
            FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Weight),
            TextColor3 = Color,
            TextScaled = true,
            TextWrapped = true,
            Text = ""
        })
    end

    return Gui,
        Line(0.08, 0.3, Color3.fromRGB(255, 196, 112), Enum.FontWeight.ExtraBold),
        Line(0.4, 0.52, Color3.fromRGB(255, 244, 226), Enum.FontWeight.SemiBold)
end

local function BuildDial(Display: BasePart): ()
    local Gui: SurfaceGui = Make("SurfaceGui", nil, {
        Name = "RadioDial",
        Adornee = Display,
        Face = Enum.NormalId.Front,
        SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
        CanvasSize = Vector2.new(520, 240),
        LightInfluence = 0,
        Brightness = 1,
        MaxDistance = 40,
        ResetOnSpawn = false
    })
    for Index: number, v in Stations.List do
        Make("TextLabel", Gui, {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(v.Dial, 0, 0, Index % 2 == 1 and 14 or 54),
            Size = UDim2.fromOffset(150, 48),
            BackgroundTransparency = 1,
            FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold),
            TextColor3 = Color3.fromRGB(26, 10, 4),
            TextSize = 44,
            Text = v.Number
        })
    end

    Gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function Radio.Start(Context: Context): ()
    local Set: Instance = Context.Folder("Furniture"):WaitForChild("Shelves"):WaitForChild("Radio")
    local Body: BasePart, Display: BasePart, Needle: BasePart =
        Set:WaitForChild("Body"), Set:WaitForChild("Display"), Set:WaitForChild("Needle")
    local TuneKnob: BasePart, VolumeKnob: BasePart = Set:WaitForChild("TuneKnob"), Set:WaitForChild("VolumeKnob")
    local TuneHome: CFrame, VolumeHome: CFrame = TuneKnob.CFrame, VolumeKnob.CFrame

    local Emitter: AudioEmitter = Make("AudioEmitter", Body, {})
    Emitter:SetDistanceAttenuation({[0] = 1, [8] = 0.85, [20] = 0.42, [34] = 0.12, [46] = 0})
    local Volume: AudioFader = Make("AudioFader", Body, {Volume = Levels[2].Volume})
    Make("Wire", Volume, {SourceInstance = Volume, TargetInstance = Emitter})

    local Music: AudioPlayer = AddPlayer(Body, Volume, nil, 0)
    local Noise: AudioPlayer, Switch: AudioPlayer =
        AddPlayer(Body, Emitter, Static, 0.14), AddPlayer(Body, Emitter, Click, 0.4)
    local Host: AudioTextToSpeech = Make("AudioTextToSpeech", Body, {AutoLocalize = false, Volume = 0.8})
    Make("Wire", Host, {SourceInstance = Host, TargetInstance = Volume})

    local Panel: BillboardGui, Heading: TextLabel, Words: TextLabel = BuildPanel(Body)
    Panel.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    BuildDial(Display)

    local Tune: ProximityPrompt = AddPrompt(Body, "Station", Enum.KeyCode.E, Enum.KeyCode.ButtonX, -64)
    local Turn: ProximityPrompt = AddPrompt(Body, "Volume", Enum.KeyCode.F, Enum.KeyCode.ButtonY, -140)

    local Station: number, Level: number = 1, 2
    local Playing: any, Spoken: any = nil, nil
    local Changed: number, Blocked: number, Checked: number = -10, 0, 1

    local function Describe(): ()
        local Next = Stations.List[Station % #Stations.List + 1]
        Tune.ActionText = `Next station: {Next.Name} {Next.Number}`
        Turn.ActionText = `Volume: {Levels[Level].Name}`
    end

    local function Speak(Item: any): ()
        if os.clock() < Blocked then
            return
        end

        Host.Text = Item.Talk
        Host.VoiceId = Stations.List[Station].Voice
        task.spawn(function()
            local Success: boolean, Result: any = pcall(Host.LoadAsync, Host)
            if not Success or Result ~= Enum.AssetFetchStatus.Success then
                Blocked = os.clock() + RetryTime

                return
            end

            if Playing == Item and Levels[Level].Volume > 0 then
                Host.TimePosition = 0
                Host:Play()
            end
        end)
    end

    local function Stop(): ()
        Music:Stop()
        Host:Pause()
        Playing = nil
    end

    local function Follow(Item: any, Elapsed: number): ()
        if Playing ~= Item then
            Stop()
            Playing = Item
            if Item.Song then
                Music.Asset = `rbxassetid://{Item.Song.Id}`
            elseif Elapsed < 3 and Spoken ~= Item then
                Spoken = Item
                Speak(Item)
            end
        end

        if not Item.Song or not Music.IsReady then
            return
        end

        if not Music.IsPlaying then
            Music.TimePosition = math.min(Elapsed, Music.TimeLength - 0.2)
            Music:Play()
        elseif math.abs(Music.TimePosition - Elapsed) > 2.5 then
            Music.TimePosition = math.min(Elapsed, Music.TimeLength - 0.2)
        end

        local Edge: number = math.clamp(math.min(Elapsed / 2, (Item.Length - Elapsed) / 3), 0, 1)
        Music.Volume = Item.Song.Volume * Edge
    end

    Tune.Triggered:Connect(function()
        Station = Station % #Stations.List + 1
        Changed = os.clock()
        Stop()
        if Level == #Levels then
            Level = 2
            Volume.Volume = Levels[Level].Volume
        end

        Noise.TimePosition = 0
        Noise:Play()
        Describe()
        TweenService:Create(
            TuneKnob,
            TweenInfo.new(StaticTime, Enum.EasingStyle.Quad),
            {CFrame = TuneHome * CFrame.Angles(0, Station * 1.2, 0)}
        ):Play()
        TweenService
            :Create(
                Needle,
                TweenInfo.new(StaticTime, Enum.EasingStyle.Back),
                {CFrame = Display.CFrame * CFrame.new((0.5 - Stations.List[Station].Dial) * Display.Size.X, 0, -0.045)}
            )
            :Play()
    end)

    Turn.Triggered:Connect(function()
        Level = Level % #Levels + 1
        Switch.TimePosition = 0
        Switch:Play()
        Volume.Volume = Levels[Level].Volume
        if Levels[Level].Volume == 0 then
            Stop()
        end

        Describe()
        TweenService:Create(VolumeKnob, TweenInfo.new(0.25), {CFrame = VolumeHome * CFrame.Angles(0, Level * 0.8, 0)})
            :Play()
    end)

    Describe()
    Needle.CFrame = Display.CFrame * CFrame.new((0.5 - Stations.List[Station].Dial) * Display.Size.X, 0, -0.045)

    Context.OnUpdate(function(DeltaTime: number)
        Checked += DeltaTime
        if Checked < 0.15 then
            return
        end

        Checked = 0
        local Distance: number = (workspace.CurrentCamera.CFrame.Position - Body.Position).Magnitude
        local Tuning: boolean, On: boolean = os.clock() - Changed < StaticTime, Levels[Level].Volume > 0
        local Flicker: number = Tuning and math.random() * 0.5 or 0.9 + math.sin(os.clock() * 2.2) * 0.1
        Display.Color = On and (Color3.fromRGB(78, 42, 16)):Lerp(Color3.fromRGB(150, 84, 32), Flicker)
            or Color3.fromRGB(34, 24, 16)

        if not On or Tuning or Distance > HearDistance then
            Stop()
            Heading.Text = On and "..." or "RADIO OFF"
            Words.Text = On and "" or "Turn the volume up to listen"

            return
        end

        local Time: number = workspace:GetServerTimeNow() - (workspace:GetAttribute("StartedAt") or 0)
        local Item: any, Elapsed: number, Following: any = Stations.Find(Station, Time)
        Follow(Item, Elapsed)
        if Distance > ReadDistance then
            return
        end

        local Current = Stations.List[Station]
        Heading.Text = Item.Song and `{Current.Name} {Current.Number}` or `{Current.Host} on {Current.Name}`
        Words.Text = Item.Song and `{Item.Song.Title}\n{Item.Song.Artist}` or Item.Talk
        if Item.Song and Item.Length - Elapsed < 12 and Following.Talk then
            Words.Text = `{Item.Song.Title}\nNext: {Current.Host}`
        end
    end)
end

return Radio