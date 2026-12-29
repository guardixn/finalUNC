--!strict
local Adverts = require(script:WaitForChild("Adverts"))
local Cast = require(script:WaitForChild("Cast"))
local Forecasts = require(script:WaitForChild("Forecasts"))
local Stories = require(script:WaitForChild("Stories"))
local Ticker = require(script:WaitForChild("Ticker"))
local Types = require(script:WaitForChild("Types"))

export type Person = Types.Person
export type Page = Types.Page
export type Line = Types.Line
export type Story = Types.Story
export type Place = Types.Place
export type Forecast = Types.Forecast
export type Advert = Types.Advert
export type Shot = Types.Shot

local PageLetters: number = 112
local LineGap: number = 0.7
local StoriesPerBlock: number = 4
local Lead: {[string]: number} = {
    Intro = 0,
    Story = 1.8,
    Breaking = 4.6,
    Weather = 1.6,
    Advert = 0.8
}
local Tail: {[string]: number} = {
    Story = 0.8,
    Weather = 0.8,
    Advert = 1.4
}
local IntroLength: number = 9

local function Paginate(Text: string, Length: number): {Page}
    local Pages: {Page} = {}
    local Current: string = ""

    local function Close(): ()
        if Current ~= "" then
            table.insert(Pages, {Text = Current, Start = 0, Length = 0})
        end

        Current = ""
    end

    for Sentence: string in string.gmatch(Text, "[^%.%?!]+[%.%?!]*") do
        local Clean: string = string.match(Sentence, "^%s*(.-)%s*$") or ""
        if Current ~= "" and #Current + #Clean >= PageLetters then
            Close()
        end

        for Word: string in string.gmatch(Clean, "%S+") do
            if #Current + #Word >= PageLetters then
                Close()
            end

            Current = Current == "" and Word or `{Current} {Word}`
        end
    end

    Close()

    local Letters: number = 0
    for _, v: Page in Pages do
        Letters += #v.Text
    end

    local Start: number = 0
    for _, v: Page in Pages do
        v.Start, v.Length = Start, Length * #v.Text / Letters
        Start += v.Length
    end

    return Pages
end

local Shots: {Shot} = {}
local Total: number = 0

local function AddShot(Kind: string, Index: number, Anchor: string, Before: number, After: number, Texts: {{Speaker: string, Text: string}}): ()
    local Lines: {Line} = {}
    local Length: number = Before
    for _, v: {Speaker: string, Text: string} in Texts do
        local Spoken: number = #v.Text / Cast[v.Speaker].Rate
        table.insert(Lines, {
            Text = v.Text,
            Speaker = v.Speaker,
            Start = Length,
            Length = Spoken,
            Pages = Paginate(v.Text, Spoken)
        })
        Length += Spoken + LineGap
    end

    Length += After
    table.insert(Shots, {
        Kind = Kind,
        Start = Total,
        Length = Length,
        Index = Index,
        Anchor = Anchor,
        Lines = Lines,
        Next = ""
    })
    Total += Length
end

local function AddStory(Index: number): ()
    local Story: Story = Stories[Index]
    local Anchor: string = Index % 2 == 1 and "Juniper" or "Magnus"

    AddShot("Story", Index, Anchor, Story.Breaking and Lead.Breaking or Lead.Story, Tail.Story, {
        {Speaker = Anchor, Text = Story.Lines[1]},
        {Speaker = Story.Field or Anchor, Text = Story.Lines[2]}
    })
end

local function AddForecast(Index: number): ()
    AddShot("Weather", Index, "Pip", Lead.Weather, Tail.Weather, {
        {Speaker = "Pip", Text = Forecasts[Index].Lines[1]},
        {Speaker = "Pip", Text = Forecasts[Index].Lines[2]}
    })
end

local function AddAdvert(Index: number): ()
    AddShot("Advert", Index, "Seller", Lead.Advert, Tail.Advert, {
        {Speaker = "Seller", Text = Adverts[Index].Text}
    })
end

local function Build(): ()
    local Block: number = 0
    for First: number = 1, #Stories, StoriesPerBlock do
        Block += 1
        AddShot("Intro", Block, "Juniper", IntroLength, 0, {})

        for Index: number = First, math.min(First + StoriesPerBlock - 1, #Stories) do
            AddStory(Index)
        end

        AddForecast((Block - 1) % #Forecasts + 1)
        AddAdvert((Block * 2 - 2) % #Adverts + 1)
        AddAdvert((Block * 2 - 1) % #Adverts + 1)
    end

    for Index: number, v: Shot in Shots do
        local Next: Shot = Shots[Index % #Shots + 1]
        v.Next = Next.Kind == "Story" and Stories[Next.Index].Title or Next.Kind == "Weather" and "THE WEATHER" or ""
    end
end

Build()

local News = {
    Cast = Cast,
    Stories = Stories,
    Forecasts = Forecasts,
    Adverts = Adverts,
    Ticker = Ticker,
    Shots = Shots,
    Length = Total
}

function News.Find(Time: number): (Shot, number)
    local Position: number = Time % Total
    local Low: number, High: number = 1, #Shots
    while Low < High do
        local Middle: number = math.ceil((Low + High) / 2)
        if Shots[Middle].Start <= Position then
            Low = Middle
        else
            High = Middle - 1
        end
    end

    return Shots[Low], Position - Shots[Low].Start
end

return News