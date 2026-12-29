local ContentProvider: ContentProvider = game:GetService("ContentProvider")
local Players: Players = game:GetService("Players")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local News = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("News"))
local Graphics = require(script:WaitForChild("Graphics"))
local Kit = require(script:WaitForChild("Kit"))
local Scenes = require(script:WaitForChild("Scenes"))
local Voice = require(script:WaitForChild("Voice"))

type Cue = {
    At: number,
    View: string
}
type Context = {
    Quality: number,
    OnUpdate: (Function: (DeltaTime: number, Time: number) -> ()) -> (),
    Folder: (Name: string) -> Instance
}

local Rates: {number} = {15, 24, 30}
local FarDistance: number = 75
local HearDistance: number = 42
local AlertLength: number = 3.8
local Inset: {number} = {772, 122, 606, 372}
local Whole: {number} = {0, 0, Kit.Width, Kit.Height}
local LeftBox: {number}, RightBox: {number} = {36, 130, 668, 372}, {736, 130, 668, 372}
local Patterns: {{{Part: number, View: string}}} = {
    {{Part = 0, View = "Insert"}, {Part = 0.62, View = "Full"}},
    {{Part = 0, View = "Wide"}, {Part = 0.24, View = "Insert"}, {Part = 0.7, View = "Medium"}},
    {{Part = 0, View = "Close"}, {Part = 0.3, View = "Insert"}, {Part = 0.72, View = "Full"}}
}
local Endings: {{{Part: number, View: string}}} = {
    {{Part = 0, View = "Full"}, {Part = 0.4, View = "Medium"}, {Part = 0.72, View = "Close"}},
    {{Part = 0, View = "Full"}, {Part = 0.55, View = "Close"}},
    {{Part = 0, View = "Medium"}, {Part = 0.36, View = "Full"}, {Part = 0.76, View = "Close"}}
}
local Glows: {[string]: Color3} = {
    Intro = Color3.fromRGB(110, 170, 255),
    Story = Color3.fromRGB(150, 164, 235),
    Weather = Color3.fromRGB(130, 190, 255),
    Breaking = Color3.fromRGB(255, 70, 70)
}

local Television = {}

local function GetCues(Shot: any): {Cue}
    local Story: any = News.Stories[Shot.Index]
    local First: any, Second: any = Shot.Lines[1], Shot.Lines[2]
    local Cues: {Cue} = {}
    for _, v: {Part: number, View: string} in Patterns[Shot.Index % 3 + 1] do
        table.insert(Cues, {At = v.Part == 0 and 0 or First.Start + First.Length * v.Part, View = v.View})
    end

    if Story.Field then
        table.insert(Cues, {At = Second.Start - 2.2, View = "Split"})
        table.insert(Cues, {At = Second.Start + 1.7, View = "Field"})

        return Cues
    end

    for _, v: {Part: number, View: string} in Endings[Shot.Index % 3 + 1] do
        table.insert(Cues, {At = Second.Start - 0.3 + Second.Length * v.Part, View = v.View})
    end

    return Cues
end

local function Blend(From: {number}, To: {number}, Alpha: number): {number}
    local Result: {number} = {}
    for Index: number, v: number in From do
        Result[Index] = v + (To[Index] - v) * Alpha
    end

    return Result
end

function Television.Build(Parent: Instance, Store: Instance): any
    local Screen: Frame = Kit.Frame(Parent, 0, 0, Kit.Width, Kit.Height, Color3.fromRGB(28, 56, 112), 1)
    Screen.ClipsDescendants = true
    Kit.Shade(Screen, Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 190, 255), 90)

    local Desk: any = Scenes.Desk(Screen, Store)
    task.wait()
    local Field: any = Scenes.Field(Screen, Store)
    task.wait()
    local Picture: any = Scenes.Picture(Screen, Store, 2)
    local Weather: any = Scenes.Weather(Screen, Store, News.Forecasts)
    local Advert: any = Scenes.Advert(Screen, Store)
    task.wait()

    local Layer: Frame = Kit.Frame(Screen, 0, 0, Kit.Width, Kit.Height, nil, 5)
    local Names: any = Graphics.Names(Layer)
    local Bar: any = Graphics.Bar(Layer)
    local Ticker: any = Graphics.Ticker(Layer, News.Ticker)
    local Top: any = Graphics.Top(Layer)
    local Intro: any = Graphics.Intro(Layer)
    local Breaking: any = Graphics.Breaking(Layer)
    local Wipe: any = Graphics.Wipe(Layer)

    local Glass: Frame = Kit.Frame(Screen, 0, 0, Kit.Width, Kit.Height, Kit.Colors.White, 9)
    Kit.Make("UIGradient", Glass, {
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.9),
            NumberSequenceKeypoint.new(0.3, 0.97),
            NumberSequenceKeypoint.new(0.31, 1),
            NumberSequenceKeypoint.new(1, 1)
        })
    })

    local Cached: any, Cues: {Cue} = nil, {}

    return function(Time: number, DeltaTime: number, GetProgress: ((Shot: any, Index: number) -> number?)?): Color3
        local Shot: any, Elapsed: number = News.Find(Time)
        local Story: any = Shot.Kind == "Story" and News.Stories[Shot.Index] or nil
        if Shot ~= Cached then
            Cached = Shot
            Cues = Story and GetCues(Shot) or {}
        end

        local Speech: any, Subtitle: string = nil, ""
        local Speaker: string, Since: number = Shot.Anchor, math.huge
        for Index: number, v: any in Shot.Lines do
            local Moment: number = Elapsed - v.Start
            if Moment < 0 then
                break
            end

            if Index == 1 or v.Speaker ~= Speaker then
                Speaker, Since = v.Speaker, Moment
            end

            local Progress: number = GetProgress and GetProgress(Shot, Index) or Moment / v.Length
            Speech = {Speaker = v.Speaker, Text = v.Text, Progress = Progress}
            for _, Page: any in v.Pages do
                if Moment >= Page.Start then
                    Subtitle = Page.Text
                end
            end
        end

        local View: string, Before: string, Held: number = "", "", 0
        for Index: number, v: Cue in Cues do
            if Elapsed >= v.At then
                View, Before, Held = v.View, Index > 1 and Cues[Index - 1].View or "", Elapsed - v.At
            end
        end

        local Alert: boolean = Story ~= nil and Story.Breaking == true and Elapsed < AlertLength
        local Grow: number = Kit.Ease(Held / 0.6)
        local ShowDesk: boolean = Story ~= nil
            and not Alert
            and View ~= "Field"
            and (View ~= "Full" or Before == "Insert" and Grow < 1)
        local Lead: number = Shot.Lines[1] and Shot.Lines[1].Start or 0
        local Lower: number = Shot.Lines[1]
                and Shot.Kind ~= "Advert"
                and math.min(Kit.Rise((Elapsed - Lead + 0.7) / 0.6), Kit.Rise((Shot.Length - Elapsed - 0.45) / 0.35))
            or 0
        local Camera: string = View == "Split" and "Medium" or View == "Full" and "Insert" or View
        local Push: number = math.min(Held / 9, 1)

        Desk(
            ShowDesk,
            View == "Split" and LeftBox or Whole,
            Time,
            DeltaTime,
            Shot.Anchor,
            Camera,
            Push,
            View == "Split" and 0 or 1,
            Speech
        )
        Field(
            View == "Field" or View == "Split",
            View == "Split" and RightBox or Whole,
            Time,
            DeltaTime,
            Shot.Index % 2 * 2 - 1,
            View == "Split" and 0 or 1,
            Speech
        )

        local Rect: {number} = Whole
        if View == "Insert" then
            Rect = {Inset[1] + (1 - Kit.Rise((Held - 0.3) / 0.7)) * 720, Inset[2], Inset[3], Inset[4]}
        elseif Before == "Insert" then
            Rect = Blend(Inset, Whole, Grow)
        end

        local ShowPicture: boolean = Story ~= nil and not Alert and (View == "Full" or View == "Insert")
        Picture(
            ShowPicture,
            Time,
            Story and Story.Picture or "",
            Story and Story.Tint or Kit.Colors.Navy,
            Rect,
            View == "Full" and Grow or 0
        )
        Weather(Shot.Kind == "Weather", Time, DeltaTime, Shot.Index, Elapsed, Speech)
        Advert(Shot.Kind == "Advert", Time, Elapsed, News.Adverts[Shot.Kind == "Advert" and Shot.Index or 1], Subtitle)
        Intro(Shot.Kind == "Intro", Elapsed)
        Breaking(Alert, Elapsed, Story and Story.Title or "")

        local OnAir: boolean = Story ~= nil and not Alert or Shot.Kind == "Weather"
        local Title: string, Tag: string = "", ""
        if Story then
            Title, Tag = Story.Title, Story.Breaking and "BREAKING" or Story.Tag
        elseif Shot.Kind == "Weather" then
            Title, Tag = News.Forecasts[Shot.Index].Title, "WEATHER"
        end

        Bar(Lower, Tag, Title, Subtitle, Story ~= nil and Story.Breaking == true)
        Ticker(OnAir, Time)
        Top(OnAir, Time, Story and View == "Field" and Story.Tag or "", View ~= "Full")

        local Left: number = Shot.Length - Elapsed
        if Left < 3.6 and Shot.Next ~= "" and OnAir then
            Names(math.min(Kit.Rise((3.6 - Left) / 0.5), Kit.Rise((Left - 0.4) / 0.4)), "NEXT", Shot.Next)
        else
            local Person: any = News.Cast[Speaker]
            Names(
                OnAir and math.min(Kit.Rise((Since - 0.5) / 0.5), Kit.Rise((5.2 - Since) / 0.4)) or 0,
                Person.Name,
                Person.Role
            )
        end

        local Cut: number = Elapsed < Shot.Length / 2 and Elapsed or -Left
        if Story and Story.Breaking and math.abs(Elapsed - AlertLength) < math.abs(Cut) then
            Cut = Elapsed - AlertLength
        end

        Wipe(Cut)

        if Shot.Kind == "Advert" then
            return News.Adverts[Shot.Index].Tint:Lerp(Kit.Colors.White, 0.35)
        end

        return Alert and Glows.Breaking
            or View == "Full" and Story.Tint:Lerp(Kit.Colors.White, 0.35)
            or Glows[Shot.Kind]
    end
end

local function IsSeen(Screen: BasePart, Distance: number): boolean
    local Camera: Camera = workspace.CurrentCamera
    if Distance > FarDistance or (Camera.CFrame.Position - Screen.Position):Dot(Screen.CFrame.LookVector) < 0 then
        return false
    end

    for _, X: number in {-0.5, 0, 0.5} do
        for _, Y: number in {-0.5, 0.5} do
            local _, Visible: boolean =
                Camera:WorldToViewportPoint(Screen.CFrame * (Screen.Size * Vector3.new(X, Y, 0)))
            if Visible then
                return true
            end
        end
    end

    return Distance < 14 and Camera.CFrame.LookVector:Dot(Screen.CFrame.LookVector) < -0.3
end

local Ready: {[string]: boolean} = {}
local function Prepare(Store: Instance, Shot: any): ()
    local Name: string? = Shot.Kind == "Story" and News.Stories[Shot.Index].Picture
        or Shot.Kind == "Advert" and News.Adverts[Shot.Index].Picture
        or nil
    if not Name or Ready[Name] then
        return
    end

    Ready[Name] = true
    task.spawn(ContentProvider.PreloadAsync, ContentProvider, {Store:FindFirstChild(Name)})
end

function Television.Start(Context: Context): ()
    local Root: Instance = Context.Folder("Screens"):WaitForChild("Television")
    local Screen: BasePart, Light: SurfaceLight =
        Root:WaitForChild("Screen"), Root:WaitForChild("Screen"):WaitForChild("Glow")
    local Store: Instance = ReplicatedStorage:WaitForChild("TelevisionProps")

    local Gui: SurfaceGui = Kit.Make("SurfaceGui", nil, {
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
        Active = false
    })
    local Draw: any = Television.Build(Gui, Store)
    Gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    local Speaker: any = Voice.new(Screen, News)

    local Pending: number, Checked: number = 1, 1
    local Seen: boolean, Heard: boolean = true, false
    local Glow: Color3 = Glows.Story

    Context.OnUpdate(function(DeltaTime: number)
        Pending += DeltaTime
        Checked += DeltaTime
        local Time: number = workspace:GetServerTimeNow() - (workspace:GetAttribute("StartedAt") or 0)

        if Checked > 0.2 then
            local Distance: number = (workspace.CurrentCamera.CFrame.Position - Screen.Position).Magnitude
            Checked, Seen, Heard = 0, IsSeen(Screen, Distance), Distance < HearDistance

            local Shot: any, Elapsed: number = News.Find(Time)
            local Following: any = News.Find(Time - Elapsed + Shot.Length + 0.01)
            Prepare(Store, Following)
            Speaker.Update(Shot, Following, Elapsed, Heard)
        end

        if not Seen or Pending < 1 / Rates[Context.Quality] - 0.002 then
            return
        end

        Glow = Glow:Lerp(Draw(Time, math.min(Pending, 0.2), Speaker.GetProgress), 0.12)
        Light.Color = Glow
        Pending = 0
    end)
end

return Television