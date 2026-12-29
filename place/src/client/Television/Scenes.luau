--!strict
local News = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("News"))

local Advert = require(script:WaitForChild("Advert"))
local Desk = require(script:WaitForChild("Desk"))
local Director = require(script.Parent.Director)
local Field = require(script:WaitForChild("Field"))
local Kit = require(script.Parent.Kit)
local Picture = require(script:WaitForChild("Picture"))
local Props = require(script.Parent.Props)
local Show = require(script:WaitForChild("Show"))
local Stage = require(script:WaitForChild("Stage"))
local Weather = require(script:WaitForChild("Weather"))

export type Scenes = {
    Desk: Desk.Desk,
    DeskState: Desk.State,
    Field: Field.Field,
    Picture: Picture.Picture,
    Weather: Weather.Weather,
    Show: Show.Show,
    ShowState: Show.State,
    Advert: Advert.Advert,
    Moving: Stage.Rect,
    Warm: number
}

local GrowTime: number = 0.6
local WarmFrames: number = 6
local PushTime: number = 9
local SlideWidth: number = 720
local LiveSide: number = -1.55
local Inset: Stage.Rect = {772, 122, 606, 372}
local LeftBox: Stage.Rect = {36, 130, 668, 372}
local RightBox: Stage.Rect = {736, 130, 668, 372}
local Insets: {[string]: boolean} = {Insert = true, Board = true}
local Cameras: {[string]: string} = {Split = "Medium", Full = "Insert"}

local Scenes = {}

function Scenes.New(Parent: Instance, Store: Instance): Scenes
    local NewDesk: Desk.Desk = Desk.New(Parent, Store)
    task.wait()
    local NewField: Field.Field = Field.New(Parent, Store)
    task.wait()
    local NewPicture: Picture.Picture = Picture.New(Parent, Store, 2)
    task.wait()
    local NewWeather: Weather.Weather = Weather.New(Parent, Store)
    task.wait()

    return {
        Desk = NewDesk,
        DeskState = {Rect = Stage.Whole, Anchor = "Juniper", Camera = "Wide", Push = 0, Covered = 1},
        Field = NewField,
        Picture = NewPicture,
        Weather = NewWeather,
        Show = Show.New(Parent, Store),
        ShowState = {Name = "", Host = "", Guest = nil, View = "Host", Push = 0},
        Advert = Advert.New(Parent, Store),
        Moving = {0, 0, 0, 0},
        Warm = 0
    }
end

local function HasPicture(Story: News.Story): boolean
    return Story.Picture ~= "" and not Story.Guest
end

function Scenes.Prepare(Self: Scenes, Shot: News.Shot): Model?
    local Story: News.Story? = Shot.Story
    if Shot.Kind == "Talk" and Story then
        local New: Model? = Show.Prepare(Self.Show, Shot.Show, Shot.Anchor, Story.Guest)
        if New then
            return New
        end
    end

    if Shot.Event then
        Field.Prepare(Self.Field, Shot.Event)
        return nil
    end

    if Story then
        return HasPicture(Story) and Props.Load(Self.Picture.Props, Story.Picture).Model or nil
    end

    return Shot.Kind == "Advert" and Props.Load(Self.Advert.Props, News.Adverts[Shot.Index].Picture).Model or nil
end

local function ShowAll(Self: Scenes): ()
    local Stages: {Stage.Stage} = {
        Self.Desk.Stage,
        Self.Field.Stage,
        Self.Picture.Stage,
        Self.Weather.Stage,
        Self.Show.Stage,
        Self.Advert.Stage
    }
    local Width: number, Height: number = Kit.Width / #Stages, Kit.Height / #Stages
    for Index: number, v: Stage.Stage in Stages do
        Stage.Show(v, {(Index - 1) * Width, 0, Width, Height})
    end
end

local function DrawDesk(Self: Scenes, State: Director.State, Grow: number, Time: number, DeltaTime: number): ()
    local View: string = State.View
    local Shown: boolean = State.Shot.Kind == "Story"
        and not State.Alert
        and View ~= "Field"
        and (View ~= "Full" or Insets[State.Before] and Grow < 1)
    if Shown then
        Self.DeskState.Rect = View == "Split" and LeftBox or Stage.Whole
        Self.DeskState.Anchor = State.Shot.Anchor
        Self.DeskState.Camera = Cameras[View] or View
        Self.DeskState.Push = math.min(State.Held / PushTime, 1)
        Self.DeskState.Covered = View == "Split" and 0 or 1
    end

    Desk.Draw(Self.Desk, Shown, Self.DeskState, Time, DeltaTime, State.Speech)
end

local function GetPictureRect(Self: Scenes, State: Director.State, Grow: number): Stage.Rect
    local Moving: Stage.Rect = Self.Moving
    if Insets[State.View] then
        Moving[1] = Inset[1] + (1 - Kit.Rise((State.Held - 0.3) / 0.7)) * SlideWidth
        Moving[2], Moving[3], Moving[4] = Inset[2], Inset[3], Inset[4]

        return Moving
    end

    if not Insets[State.Before] then
        return Stage.Whole
    end

    for Index = 1, #Inset do
        Moving[Index] = Inset[Index] + (Stage.Whole[Index] - Inset[Index]) * Grow
    end

    return Moving
end

local function DrawPicture(Self: Scenes, State: Director.State, Grow: number, Time: number): ()
    local Story: News.Story? = State.Story
    local Full: boolean = State.View == "Full"

    Picture.Draw(
        Self.Picture,
        Story ~= nil and not State.Alert and (Full or Insets[State.View]),
        Story and Story.Picture or "",
        Story and Story.Tint or Kit.Colors.Navy,
        GetPictureRect(Self, State, Grow),
        Full and Grow or 0,
        Time
    )
end

local function DrawShow(Self: Scenes, State: Director.State, Grow: number, Time: number, DeltaTime: number): ()
    local Shot: News.Shot, Story: News.Story? = State.Shot, State.Story
    if Shot.Kind ~= "Talk" or not Story or State.View == "Full" and not (Insets[State.Before] and Grow < 1) then
        Show.Draw(Self.Show, nil, Time, DeltaTime, nil)
        return
    end

    Self.ShowState.Name, Self.ShowState.Host, Self.ShowState.Guest = Shot.Show, Shot.Anchor, Story.Guest
    Self.ShowState.View = State.View == "Full" and State.Before or State.View
    Self.ShowState.Push = math.min(State.Held / PushTime, 1)
    Show.Draw(Self.Show, Self.ShowState, Time, DeltaTime, State.Speech)
end

local function DrawField(Self: Scenes, State: Director.State, Time: number, DeltaTime: number): ()
    local Event: string?, Split: boolean = State.Shot.Event, State.View == "Split"

    Field.Draw(
        Self.Field,
        Event ~= nil or Split or State.View == "Field",
        Split and RightBox or Stage.Whole,
        Event and LiveSide or State.Shot.Index % 2 * 2 - 1,
        Split and 0 or 1,
        Time,
        DeltaTime,
        State.Speech
    )
    Field.DrawEvent(Self.Field, Event, State.Elapsed, State.Story ~= nil and State.Story.Breaking == true)
end

function Scenes.Draw(Self: Scenes, State: Director.State, Time: number, DeltaTime: number): ()
    if Self.Warm < WarmFrames then
        Self.Warm += 1
        ShowAll(Self)
        return
    end

    local Shot: News.Shot, Grow: number = State.Shot, Kit.Ease(State.Held / GrowTime)

    DrawDesk(Self, State, Grow, Time, DeltaTime)
    DrawShow(Self, State, Grow, Time, DeltaTime)
    DrawField(Self, State, Time, DeltaTime)
    DrawPicture(Self, State, Grow, Time)
    Weather.Draw(Self.Weather, Shot.Kind == "Weather", Shot.Index, State.Elapsed, Time, DeltaTime, State.Speech)

    local Next: News.Advert? = Shot.Kind == "Advert" and News.Adverts[Shot.Index] or nil
    Advert.Draw(Self.Advert, Next, State.Elapsed, State.Subtitle, Time)
end

return Scenes