--!strict
local ContentProvider: ContentProvider = game:GetService("ContentProvider")
local Players: Players = game:GetService("Players")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Director = require(script:WaitForChild("Director"))
local Graphics = require(script:WaitForChild("Graphics"))
local Kit = require(script:WaitForChild("Kit"))
local News = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("News"))
local Schedule = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Schedule"))
local Sets = require(script:WaitForChild("Sets"))
local Scenes = require(script:WaitForChild("Scenes"))
local Types = require(script.Parent.Core.Types)
local View = require(script.Parent.Core.View)
local Voice = require(script:WaitForChild("Voice"))

type Show = {
    Gui: SurfaceGui,
    Scale: UIScale,
    Scenes: Scenes.Scenes,
    Graphics: Graphics.Graphics,
    State: Director.State
}

local DrawRate: number = 60
local VoiceRate: number = 5
local SettleTime: number = 1.5
local FarDistance: number = 75
local HalfDistance: number = 34
local HearLow: Vector3 = Vector3.new(-6, 3, 2)
local HearHigh: Vector3 = Vector3.new(14, 13, 26)
local ScreenRadius: number = 10.5
local LongestStep: number = 0.2
local GlowSpeed: number = 3.8
local FirstGlow: Color3 = Color3.fromRGB(150, 164, 235)
local AlertGlow: Color3 = Color3.fromRGB(255, 70, 70)
local Glows: {[string]: Color3} = {
    Intro = Color3.fromRGB(110, 170, 255),
    Story = FirstGlow,
    Weather = Color3.fromRGB(130, 190, 255)
}

local Television = {}

local function Build(Screen: BasePart, Store: Instance): Show
    local Gui: SurfaceGui = Kit.Make(Instance.new("SurfaceGui"), Players.LocalPlayer:WaitForChild("PlayerGui"), {
        Name = "Television",
        Adornee = Screen,
        Face = Enum.NormalId.Front,
        SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
        CanvasSize = Vector2.new(Kit.Width, Kit.Height),
        LightInfluence = 0,
        Brightness = 1.15,
        ClipsDescendants = true,
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Active = false,
        Enabled = false
    })
    local Back: Frame = Kit.Frame(Gui, 0, 0, Kit.Width, Kit.Height, Color3.fromRGB(28, 56, 112), 1)
    Back.ClipsDescendants = true
    Kit.Shade(Back, Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 190, 255), 90)

    local Show: Show = {
        Gui = Gui,
        Scale = Kit.Make(Instance.new("UIScale"), Back, {Scale = 1}),
        Scenes = Scenes.New(Back, Store),
        Graphics = Graphics.New(Back),
        State = Director.New()
    }
    Gui.Enabled = true

    return Show
end

local function GetGlow(State: Director.State): Color3
    local Shot: News.Shot, Story: News.Story? = State.Shot, State.Story
    if State.Alert then
        return AlertGlow
    end

    if Shot.Kind == "Advert" then
        return News.Adverts[Shot.Index].Tint:Lerp(Kit.Colors.White, 0.35)
    end

    if Shot.Event then
        return News.Events[Shot.Event].Tint:Lerp(Kit.Colors.White, 0.35)
    end

    local Look: Sets.Look? = Sets[Shot.Show]
    if Story and State.View == "Full" then
        return Story.Tint:Lerp(Kit.Colors.White, 0.35)
    end

    return Look and Look.Accent:Lerp(Kit.Colors.White, 0.35) or Glows[Shot.Kind] or FirstGlow
end

local Ready: {[Model]: boolean} = {}
local function Prepare(Show: Show, Shot: News.Shot): ()
    local Prop: Model? = Scenes.Prepare(Show.Scenes, Shot)
    if Prop and not Ready[Prop] then
        Ready[Prop] = true
        task.spawn(ContentProvider.PreloadAsync, ContentProvider, {Prop})
    end
end

-- The news is only for the couch in front of the television, not for the room or the stairs
local function IsOnCouch(): boolean
    local Character: Model? = Players.LocalPlayer.Character
    local Root: Instance? = Character and Character:FindFirstChild("HumanoidRootPart")
    if not Root or not Root:IsA("BasePart") then
        return false
    end

    return Root.Position:Max(HearLow) == Root.Position and Root.Position:Min(HearHigh) == Root.Position
end

local function StartVoice(Context: Types.Context, Speaker: Voice.Voice, Show: Show): ()
    Context.Every("Television voice", VoiceRate, function()
        local Time: number = Schedule.Now()
        local Shot: News.Shot, Elapsed: number = Schedule.Shot(Time)
        local Next: News.Shot = Schedule.NextShot(Time)

        if Elapsed > SettleTime then
            Prepare(Show, Next)
            if Next.Kind == "Intro" then
                Prepare(Show, Schedule.NextShot(Time - Elapsed + Shot.Length + 0.05))
            end
        end

        Voice.Update(Speaker, Shot, Next, Elapsed, IsOnCouch())
    end)
end

function Television.Start(Context: Types.Context): ()
    local Screen: BasePart = Context.Folder("Screens"):WaitForChild("Television"):WaitForChild("Screen") :: BasePart
    local Light: SurfaceLight = Screen:WaitForChild("Glow") :: SurfaceLight
    local Store: Instance = ReplicatedStorage:WaitForChild("TelevisionProps")
    local Place: Vector3, Front: Vector3 = Screen.Position, Screen.CFrame.LookVector
    local Speaker: Voice.Voice = Voice.New(Screen)
    local Show: Show = Build(Screen, Store)
    local Glow: Color3, Step: number, Pending: number = FirstGlow, 0, 1

    local function GetProgress(Line: News.Line): number?
        return Voice.GetProgress(Speaker, Line)
    end

    Context.OnQuality(function(Settings: Types.Settings)
        Step = 1 / Settings.Television
        Show.Scale.Scale = Settings.Canvas
        Show.Gui.CanvasSize = Vector2.new(Kit.Width, Kit.Height) * Settings.Canvas
    end)
    Context.Every("Television", DrawRate, function(DeltaTime: number)
        Pending += DeltaTime
        if Pending < (View.Distance(Place) > HalfDistance and Step * 2 or Step) - 0.002 then
            return
        end

        local Time: number, Length: number = Schedule.Now(), math.min(Pending, LongestStep)
        Pending = 0
        Director.Read(Show.State, Time, GetProgress)
        Scenes.Draw(Show.Scenes, Show.State, Time, Length)
        Graphics.Draw(Show.Graphics, Show.State, Time)
        Glow = Glow:Lerp(GetGlow(Show.State), math.min(Length * GlowSpeed, 1))
        Light.Color = Glow
    end, function()
        return View.Near(Place, ScreenRadius, FarDistance) and View.Faces(Place, Front)
    end)
    StartVoice(Context, Speaker, Show)
end

return Television