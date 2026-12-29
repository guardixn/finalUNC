--!strict
local Cast = require(script.Parent.Cast)
local Types = require(script.Parent.Types)

type Speech = {
    Speaker: string,
    Text: string,
    At: number?
}

local LineGap: number = 0.7
local ReportTail: number = 2
local Lead: {[string]: number} = {Story = 1.8, Breaking = 4.6, Talk = 1.4, Weather = 1.6, Advert = 0.8}
local Tail: {[string]: number} = {Story = 0.8, Talk = 0.9, Weather = 0.8, Advert = 1.4}

local Shots = {}

local function AddLines(Shot: Types.Shot, Start: number, Texts: {Speech}): number
    local Time: number = Start
    for _, v: Speech in Texts do
        local Length: number = #v.Text / Cast[v.Speaker].Rate
        Time = v.At or Time
        table.insert(Shot.Lines, {Text = v.Text, Speaker = v.Speaker, Start = Time, Length = Length, Pages = nil})
        Time += Length + LineGap
    end

    return Time
end

function Shots.Opening(Show: string, Host: string, Length: number): Types.Shot
    return {Kind = "Intro", Show = Show, Index = 1, Length = Length, Anchor = Host, Lines = {}, Title = ""}
end

function Shots.Story(Kind: string, Show: string, Index: number, Anchor: string, Story: Types.Story): Types.Shot
    local Shot: Types.Shot = {
        Kind = Kind,
        Show = Show,
        Index = Index,
        Length = 0,
        Anchor = Anchor,
        Lines = {},
        Title = Story.Title,
        Story = Story
    }
    local Texts: {Speech} = {}
    for Number: number, v: string in Story.Lines do
        Texts[Number] = {Speaker = Number == 2 and (Story.Field or Story.Guest) or Anchor, Text = v}
    end

    Shot.Length = AddLines(Shot, Story.Breaking and Lead.Breaking or Lead[Kind], Texts) + Tail[Kind]

    return Shot
end

function Shots.Forecast(Show: string, Index: number, Host: string, Forecast: Types.Forecast): Types.Shot
    local Shot: Types.Shot =
        {Kind = "Weather", Show = Show, Index = Index, Length = 0, Anchor = Host, Lines = {}, Title = Forecast.Title}
    local Texts: {Speech} = {}
    for Number: number, v: string in Forecast.Lines do
        Texts[Number] = {Speaker = Host, Text = v}
    end

    Shot.Length = AddLines(Shot, Lead.Weather, Texts) + Tail.Weather

    return Shot
end

function Shots.Advert(Index: number, Advert: Types.Advert): Types.Shot
    local Shot: Types.Shot =
        {Kind = "Advert", Show = "", Index = Index, Length = 0, Anchor = "Seller", Lines = {}, Title = ""}
    Shot.Length = AddLines(Shot, Lead.Advert, {{Speaker = "Seller", Text = Advert.Text}}) + Tail.Advert

    return Shot
end

function Shots.Live(Name: string, Event: Types.Event): Types.Shot
    local Shot: Types.Shot = {
        Kind = "Live",
        Show = "News",
        Index = 1,
        Length = Event.Length,
        Anchor = "Carl",
        Lines = {},
        Title = Event.Title,
        Event = Name
    }
    local Texts: {Speech} = {}
    for Number: number, v: Types.Report in Event.Reports do
        Texts[Number] = {Speaker = "Carl", Text = v.Text, At = v.At}
    end

    Shot.Length = math.max(AddLines(Shot, 0, Texts) + ReportTail, Event.Length)

    return Shot
end

return Shots