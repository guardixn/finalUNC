--!strict
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local News = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("News"))
local Schedule = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Schedule"))

local Kit = require(script.Parent.Kit)

type Cue = {
    At: number,
    View: string
}
type Step = {
    Part: number,
    View: string
}
export type GetProgress = (Line: News.Line) -> number?
export type State = {
    Shot: News.Shot,
    Story: News.Story?,
    Cues: {Cue},
    Elapsed: number,
    Speaker: string,
    Since: number,
    Voice: Kit.Speech,
    Speech: Kit.Speech?,
    Subtitle: string,
    View: string,
    Before: string,
    Held: number,
    Alert: boolean
}

local AlertLength: number = 3.8
local Patterns: {{Step}} = {
    {{Part = 0, View = "Insert"}, {Part = 0.62, View = "Full"}},
    {{Part = 0, View = "Wide"}, {Part = 0.24, View = "Insert"}, {Part = 0.7, View = "Medium"}},
    {{Part = 0, View = "Close"}, {Part = 0.3, View = "Insert"}, {Part = 0.72, View = "Full"}}
}
local Endings: {{Step}} = {
    {{Part = 0, View = "Full"}, {Part = 0.4, View = "Medium"}, {Part = 0.72, View = "Close"}},
    {{Part = 0, View = "Full"}, {Part = 0.55, View = "Close"}},
    {{Part = 0, View = "Medium"}, {Part = 0.36, View = "Full"}, {Part = 0.76, View = "Close"}}
}

local Director = {AlertLength = AlertLength}

local function GetCues(Shot: News.Shot, Story: News.Story): {Cue}
    local First: News.Line, Second: News.Line = Shot.Lines[1], Shot.Lines[2]
    local Cues: {Cue} = {}
    for _, v: Step in Patterns[Shot.Index % 3 + 1] do
        table.insert(Cues, {At = v.Part == 0 and 0 or First.Start + First.Length * v.Part, View = v.View})
    end

    if Story.Field then
        table.insert(Cues, {At = Second.Start - 2.2, View = "Split"})
        table.insert(Cues, {At = Second.Start + 1.7, View = "Field"})

        return Cues
    end

    for _, v: Step in Endings[Shot.Index % 3 + 1] do
        table.insert(Cues, {At = Second.Start - 0.3 + Second.Length * v.Part, View = v.View})
    end

    return Cues
end

function Director.New(): State
    return {
        Shot = News.Shots[1],
        Story = nil,
        Cues = {},
        Elapsed = 0,
        Speaker = "",
        Since = math.huge,
        Voice = {Speaker = "", Text = "", Progress = 0},
        Speech = nil,
        Subtitle = "",
        View = "",
        Before = "",
        Held = 0,
        Alert = false
    }
end

local function ReadLines(State: State, GetProgress: GetProgress): ()
    State.Speech, State.Subtitle = nil, ""
    State.Speaker, State.Since = State.Shot.Anchor, math.huge
    for Index: number, v: News.Line in State.Shot.Lines do
        local Moment: number = State.Elapsed - v.Start
        if Moment < 0 then
            return
        end

        if Index == 1 or v.Speaker ~= State.Speaker then
            State.Speaker, State.Since = v.Speaker, Moment
        end

        State.Voice.Speaker, State.Voice.Text = v.Speaker, v.Text
        State.Voice.Progress = GetProgress(v) or Moment / v.Length
        State.Speech = State.Voice
        for _, Page: News.Page in v.Pages do
            if Moment >= Page.Start then
                State.Subtitle = Page.Text
            end
        end
    end
end

local function ReadCues(State: State): ()
    State.View, State.Before, State.Held = "", "", 0
    for _, v: Cue in State.Cues do
        if State.Elapsed < v.At then
            return
        end

        State.Before = State.View
        State.View, State.Held = v.View, State.Elapsed - v.At
    end
end

function Director.Read(State: State, Time: number, GetProgress: GetProgress): ()
    local Shot: News.Shot, Elapsed: number = Schedule.Shot(Time)
    local Story: News.Story? = Shot.Kind == "Story" and News.Stories[Shot.Index] or nil
    if State.Shot ~= Shot or State.Story ~= Story then
        State.Shot, State.Story = Shot, Story
        State.Cues = Story and GetCues(Shot, Story) or {}
    end

    State.Elapsed = Elapsed
    State.Alert = Story ~= nil and Story.Breaking == true and Elapsed < AlertLength
    ReadLines(State, GetProgress)
    ReadCues(State)
end

return Director