--!strict
local News = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("News"))

local Bar = require(script:WaitForChild("Bar"))
local Breaking = require(script:WaitForChild("Breaking"))
local Director = require(script.Parent.Director)
local Intro = require(script:WaitForChild("Intro"))
local Kit = require(script.Parent.Kit)
local Names = require(script:WaitForChild("Names"))
local Ticker = require(script:WaitForChild("Ticker"))
local Top = require(script:WaitForChild("Top"))
local Wipe = require(script:WaitForChild("Wipe"))

export type Graphics = {
    Names: Names.Names,
    Bar: Bar.Bar,
    Ticker: Ticker.Ticker,
    Top: Top.Top,
    Intro: Intro.Intro,
    Breaking: Breaking.Breaking,
    Wipe: Wipe.Wipe
}

local NextTime: number = 3.6
local NameTime: number = 5.2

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

function Graphics.New(Parent: Instance): Graphics
    local Layer: Frame = Kit.Frame(Parent, 0, 0, Kit.Width, Kit.Height, nil, 5)
    local Result: Graphics = {
        Names = Names.New(Layer),
        Bar = Bar.New(Layer),
        Ticker = Ticker.New(Layer, News.Ticker),
        Top = Top.New(Layer),
        Intro = Intro.New(Layer),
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
        Bar.Draw(Self.Bar, Shown, Urgent and "BREAKING" or Story.Tag, Story.Title, State.Subtitle, Urgent)
    elseif Shot.Kind == "Weather" then
        Bar.Draw(Self.Bar, Shown, "WEATHER", News.Forecasts[Shot.Index].Title, State.Subtitle, false)
    else
        Bar.Draw(Self.Bar, 0, "", "", "", false)
    end
end

local function DrawNames(Self: Graphics, State: Director.State, OnAir: boolean): ()
    local Left: number = State.Shot.Length - State.Elapsed
    if Left < NextTime and State.Shot.Next ~= "" and OnAir then
        local Shown: number = math.min(Kit.Rise((NextTime - Left) / 0.5), Kit.Rise((Left - 0.4) / 0.4))
        Names.Draw(Self.Names, Shown, "NEXT", State.Shot.Next)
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

function Graphics.Draw(Self: Graphics, State: Director.State, Time: number): ()
    local Story: News.Story? = State.Story
    local OnAir: boolean = Story ~= nil and not State.Alert or State.Shot.Kind == "Weather"

    Intro.Draw(Self.Intro, State.Shot.Kind == "Intro", State.Elapsed)
    Breaking.Draw(Self.Breaking, State.Alert, State.Elapsed, Story and Story.Title or "")
    DrawBar(Self, State)
    Ticker.Draw(Self.Ticker, OnAir, Time)
    Top.Draw(Self.Top, OnAir, Time, Story and State.View == "Field" and Story.Tag or "", State.View ~= "Full")
    DrawNames(Self, State, OnAir)
    Wipe.Draw(Self.Wipe, GetCut(State))
end

return Graphics