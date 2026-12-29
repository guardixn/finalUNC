--!strict
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local News = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("News"))
local Schedule = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Schedule"))

local Bar = require(script:WaitForChild("Bar"))
local Breaking = require(script:WaitForChild("Breaking"))
local Director = require(script.Parent.Director)
local Intro = require(script:WaitForChild("Intro"))
local Kit = require(script.Parent.Kit)
local Names = require(script:WaitForChild("Names"))
local Opener = require(script:WaitForChild("Opener"))
local Sets = require(script.Parent.Sets)
local Ticker = require(script:WaitForChild("Ticker"))
local Top = require(script:WaitForChild("Top"))
local Wipe = require(script:WaitForChild("Wipe"))

export type Graphics = {
    Names: Names.Names,
    Bar: Bar.Bar,
    Ticker: Ticker.Ticker,
    Top: Top.Top,
    Intro: Intro.Intro,
    Opener: Opener.Opener,
    Styles: {[string]: Bar.Style},
    Breaking: Breaking.Breaking,
    Wipe: Wipe.Wipe
}

local NextTime: number = 3.6
local NameTime: number = 5.2
local RenewTime: number = 1

local Graphics = {}

local function AddGlass(Parent: Instance): ()
    local Glass: Frame = Kit.Frame(Parent, 0, 0, Kit.Width, Kit.Height, Kit.Colors.White, 9)
    Kit.Make(Instance.new("UIGradient"), Glass, {
        Rotation = 35,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.9),
            NumberSequenceKeypoint.new(0.3, 0.97),
            NumberSequenceKeypoint.new(0.31, 1),
            NumberSequenceKeypoint.new(1, 1)
        })
    })
end

local function GetStyles(): {[string]: Bar.Style}
    local Styles: {[string]: Bar.Style} = {}
    for Name: string, v: Sets.Look in Sets do
        Styles[Name] = {
            Strip = ColorSequence.new(v.Accent:Lerp(v.Dark, 0.35), v.Dark),
            Tag = Kit.Colors.White,
            Ink = v.Accent:Lerp(v.Dark, 0.3)
        }
    end

    return Styles
end

function Graphics.New(Parent: Instance): Graphics
    local Layer: Frame = Kit.Frame(Parent, 0, 0, Kit.Width, Kit.Height, nil, 5)
    local Result: Graphics = {
        Names = Names.New(Layer),
        Bar = Bar.New(Layer),
        Ticker = Ticker.New(Layer, News.Ticker),
        Top = Top.New(Layer),
        Intro = Intro.New(Layer),
        Opener = Opener.New(Layer),
        Styles = GetStyles(),
        Breaking = Breaking.New(Layer),
        Wipe = Wipe.New(Layer)
    }

    AddGlass(Parent)

    return Result
end

local function DrawBar(Self: Graphics, State: Director.State): ()
    local Shot: News.Shot, Story: News.Story? = State.Shot, State.Story
    local First: News.Line? = Shot.Lines[1]
    local Shown: number = 0
    if First and Shot.Kind ~= "Advert" then
        local Come: number = Kit.Rise((State.Elapsed - First.Start + 0.7) / 0.6)
        Shown = math.min(Come, Kit.Rise((Shot.Length - State.Elapsed - 0.45) / 0.35))
    end

    if Story then
        local Urgent: boolean = Story.Breaking == true
        local Style: Bar.Style = Urgent and Bar.Urgent or Self.Styles[Shot.Show] or Bar.Calm
        Bar.Draw(Self.Bar, Shown, Urgent and "BREAKING" or Story.Tag, Story.Title, State.Subtitle, Style)
    elseif Shot.Kind == "Weather" then
        Bar.Draw(Self.Bar, Shown, "WEATHER", Shot.Title, State.Subtitle, Bar.Calm)
    elseif Shot.Event then
        Bar.Draw(Self.Bar, Shown, "LIVE", Shot.Title, State.Subtitle, Bar.Urgent)
    else
        Bar.Draw(Self.Bar, 0, "", "", "", Bar.Calm)
    end
end

local function GetNext(Time: number): string
    local Next: News.Shot = Schedule.NextShot(Time)

    return Next.Kind == "Intro" and News.Shows[Next.Show].Name or Next.Title
end

local function DrawNames(Self: Graphics, State: Director.State, OnAir: boolean, Time: number): ()
    local Left: number = State.Shot.Length - State.Elapsed
    local Next: string = Left < NextTime and OnAir and GetNext(Time) or ""
    if Next ~= "" then
        local Shown: number = math.min(Kit.Rise((NextTime - Left) / 0.5), Kit.Rise((Left - 0.4) / 0.4))
        Names.Draw(Self.Names, Shown, "NEXT", Next)
        return
    end

    local Person: News.Person = News.Cast[State.Speaker]
    local Shown: number = math.min(Kit.Rise((State.Since - 0.5) / 0.5), Kit.Rise((NameTime - State.Since) / 0.4))

    Names.Draw(Self.Names, OnAir and Shown or 0, Person.Name, Person.Role)
end

local function GetCut(State: Director.State): number
    local Elapsed: number, Length: number = State.Elapsed, State.Shot.Length
    local Cut: number = Elapsed < Length / 2 and Elapsed or Elapsed - Length
    local AfterAlert: number = Elapsed - Director.AlertLength
    if State.Story and State.Story.Breaking and math.abs(AfterAlert) < math.abs(Cut) then
        return AfterAlert
    end

    return Cut
end

local function RenewTicker(Self: Graphics, Time: number): ()
    local Latest: {string} = {}
    for _, v: Schedule.Past in Schedule.Log() do
        local Lines: {string} = News.Events[v.Name].Ticker
        local Minutes: number = math.max((Time - v.End) // 60, 1)
        table.insert(Latest, `{Lines[v.End % #Lines + 1]} ({Minutes} min ago)`)
    end

    Ticker.Renew(Self.Ticker, Latest)
end

function Graphics.Draw(Self: Graphics, State: Director.State, Time: number): ()
    local Shot: News.Shot, Story: News.Story? = State.Shot, State.Story
    local OnAir: boolean = Story ~= nil and not State.Alert or Shot.Kind == "Weather" or Shot.Event ~= nil
    local IsNews: boolean = Shot.Show == "News"

    Intro.Draw(Self.Intro, Shot.Kind == "Intro" and IsNews, State.Elapsed)
    Opener.Draw(Self.Opener, Shot.Kind == "Intro" and not IsNews, Shot.Show, State.Elapsed, Shot.Length)
    Breaking.Draw(Self.Breaking, State.Alert, State.Elapsed, Story and Story.Title or "")
    DrawBar(Self, State)
    if Shot.Kind == "Intro" and State.Elapsed < RenewTime then
        RenewTicker(Self, Time)
    end

    Ticker.Draw(Self.Ticker, OnAir, Time)
    Top.Draw(
        Self.Top,
        OnAir,
        Time,
        Shot.Event and News.Events[Shot.Event].Tag or Story and State.View == "Field" and Story.Tag or "",
        Shot.Kind ~= "Talk" and State.View ~= "Full",
        Shot.Kind ~= "Talk"
    )
    DrawNames(Self, State, OnAir, Time)
    Wipe.Draw(Self.Wipe, GetCut(State))
end

return Graphics