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
local Boards: {{Step}} = {
    {{Part = 0, View = "Board"}, {Part = 0.6, View = "Full"}},
    {{Part = 0, View = "Host"}, {Part = 0.3, View = "Board"}, {Part = 0.72, View = "Full"}},
    {{Part = 0, View = "Full"}, {Part = 0.34, View = "Host"}, {Part = 0.66, View = "Board"}}
}
local Closings: {{Step}} = {
    {{Part = 0, View = "Board"}, {Part = 0.45, View = "Near"}},
    {{Part = 0, View = "Near"}, {Part = 0.5, View = "Host"}},
    {{Part = 0, View = "Host"}, {Part = 0.4, View = "Near"}}
}
local Sofas: {{Step}} = {
    {{Part = 0, View = "Pair"}, {Part = 0.45, View = "Ask"}},
    {{Part = 0, View = "Answer"}, {Part = 0.4, View = "Pair"}, {Part = 0.72, View = "Answer"}},
    {{Part = 0, View = "Ask"}, {Part = 0.6, View = "Pair"}}
}
local Alerts: {{Step}} = {{{Part = 0, View = "Medium"}, {Part = 0.5, View = "Close"}}}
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

local function GetPatterns(Shot: News.Shot, Story: News.Story): {{Step}}
    if Shot.Kind == "Talk" then
        return Story.Guest and Sofas or {Boards[Shot.Index % #Boards + 1], Closings[Shot.Index % #Closings + 1]}
    end

    return Story.Picture == "" and Alerts
        or {Patterns[Shot.Index % #Patterns + 1], Endings[Shot.Index % #Endings + 1]}
end

local function GetCues(Shot: News.Shot, Story: News.Story): {Cue}
    local Cues: {Cue}, Steps: {{Step}} = {}, GetPatterns(Shot, Story)
    for Index: number, Line: News.Line in Shot.Lines do
        if Story.Field and Index > 1 then
            table.insert(Cues, {At = Line.Start - 2.2, View = "Split"})
            table.insert(Cues, {At = Line.Start + 1.7, View = "Field"})
            continue
        end

        for _, v: Step in Steps[Index] do
            local Start: number = Index == 1 and v.Part == 0 and 0 or Line.Start - 0.3
            table.insert(Cues, {At = Start + Line.Length * v.Part, View = v.View})
        end
    end

    return Cues
end

function Director.New(): State
    return {
        Shot = News.Openings.News,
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
        for _, Page: News.Page in News.GetPages(v) do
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
    local Story: News.Story? = Shot.Story
    if State.Shot ~= Shot then
        State.Shot, State.Story = Shot, Story
        State.Cues = Story and GetCues(Shot, Story) or {}
    end

    State.Elapsed = Elapsed
    State.Alert = Story ~= nil and Story.Breaking == true and Elapsed < AlertLength
    ReadLines(State, GetProgress)
    ReadCues(State)
end

return Director