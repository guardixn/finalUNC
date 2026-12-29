--!strict
local Adverts = require(script:WaitForChild("Adverts"))
local Cast = require(script:WaitForChild("Cast"))
local Events = require(script:WaitForChild("Events"))
local Facts = require(script:WaitForChild("Facts"))
local Forecasts = require(script:WaitForChild("Forecasts"))
local Guests = require(script:WaitForChild("Guests"))
local Kitchen = require(script:WaitForChild("Kitchen"))
local Letters = require(script:WaitForChild("Letters"))
local Lost = require(script:WaitForChild("Lost"))
local Mystery = require(script:WaitForChild("Mystery"))
local Pages = require(script:WaitForChild("Pages"))
local Shots = require(script:WaitForChild("Shots"))
local Sports = require(script:WaitForChild("Sports"))
local Stories = require(script:WaitForChild("Stories"))
local Tech = require(script:WaitForChild("Tech"))
local Ticker = require(script:WaitForChild("Ticker"))
local Types = require(script:WaitForChild("Types"))

export type Person = Types.Person
export type Page = Types.Page
export type Line = Types.Line
export type Story = Types.Story
export type Place = Types.Place
export type Forecast = Types.Forecast
export type Advert = Types.Advert
export type Event = Types.Event
export type Show = Types.Show
export type Shot = Types.Shot

local Anchors: {string} = {"Juniper", "Magnus"}

local Shows: {[string]: Show} = {
    News = {
        Name = "SNOWFALL NEWS",
        Slogan = "24 hours of snow. Every hour.",
        Host = "Juniper",
        Opening = 9,
        Block = 4,
        InOrder = false,
        Shots = {}
    },
    Weather = {
        Name = "WEATHER WITH THE PENGUIN",
        Slogan = "Live from the fridge",
        Host = "Pip",
        Opening = 4,
        Block = 1,
        InOrder = false,
        Shots = {}
    },
    Facts = {
        Name = "DID YOU KNOW?",
        Slogan = "True things with Professor Hoot",
        Host = "Hoot",
        Opening = 5,
        Block = 4,
        InOrder = false,
        Shots = {}
    },
    Tech = {
        Name = "TECH CORNER",
        Slogan = "How games and code work",
        Host = "Byte",
        Opening = 5,
        Block = 2,
        InOrder = false,
        Shots = {}
    },
    Sports = {
        Name = "VILLAGE SPORTS",
        Slogan = "Slow motion is our normal speed",
        Host = "Dash",
        Opening = 5,
        Block = 3,
        InOrder = false,
        Shots = {}
    },
    Lost = {
        Name = "LOST AND FOUND",
        Slogan = "Somebody misses it",
        Host = "Nibble",
        Opening = 5,
        Block = 2,
        InOrder = false,
        Shots = {}
    },
    Letters = {
        Name = "ASK THE ELF",
        Slogan = "He has seen worse",
        Host = "Thimble",
        Opening = 5,
        Block = 2,
        InOrder = false,
        Shots = {}
    },
    Kitchen = {
        Name = "THE LITTLE KITCHEN",
        Slogan = "One dish. One nervous cook.",
        Host = "Crumb",
        Opening = 5,
        Block = 1,
        InOrder = false,
        Shots = {}
    },
    Mystery = {
        Name = "INSPECTOR SHELL",
        Slogan = "The case of the silent bell",
        Host = "Shell",
        Opening = 6,
        Block = 1,
        InOrder = true,
        Shots = {}
    },
    Guests = {
        Name = "SOFA TALK",
        Slogan = "Magnus Floe asks. Somebody answers.",
        Host = "Magnus",
        Opening = 5,
        Block = 1,
        InOrder = false,
        Shots = {}
    }
}
local Talks: {[string]: {Story}} = {
    Facts = Facts,
    Tech = Tech,
    Sports = Sports,
    Lost = Lost,
    Letters = Letters,
    Kitchen = Kitchen,
    Mystery = Mystery,
    Guests = Guests
}
local Openings: {[string]: Shot} = {}
local Breaks: {Shot} = {}
local Inserts: {[string]: {Shot}} = {}

for Name: string, v: Show in Shows do
    Openings[Name] = Shots.Opening(Name, v.Host, v.Opening)
end

for Index: number, v: Story in Stories do
    Shows.News.Shots[Index] = Shots.Story("Story", "News", Index, Anchors[(Index - 1) % #Anchors + 1], v)
end

for Index: number, v: Forecast in Forecasts do
    Shows.Weather.Shots[Index] = Shots.Forecast("Weather", Index, "Pip", v)
end

for Name: string, List: {Story} in Talks do
    for Index: number, v: Story in List do
        Shows[Name].Shots[Index] = Shots.Story("Talk", Name, Index, Shows[Name].Host, v)
    end
end

for Index: number, v: Advert in Adverts do
    Breaks[Index] = Shots.Advert(Index, v)
end

local News = {
    Cast = Cast,
    Shows = Shows,
    Openings = Openings,
    Breaks = Breaks,
    Events = Events,
    Forecasts = Forecasts,
    Adverts = Adverts,
    Ticker = Ticker,
    GetPages = Pages.Get
}

local function NewLive(Name: string): {Shot}
    local Event: Event = Events[Name]
    local Alert: Story = {
        Title = Event.Title,
        Tag = Event.Tag,
        Picture = "",
        Tint = Event.Tint,
        Lines = {Event.Announcement},
        Breaking = true
    }

    return {Shots.Story("Story", "News", 1, Event.Anchor, Alert), Shots.Live(Name, Event)}
end

function News.GetInsert(Kind: string, Name: string, Seed: number): {Shot}
    local Number: number = Seed % #Events[Name].After + 1
    local Key: string = Kind == "Live" and `Live {Name}` or `After {Name} {Number}`
    local Known: {Shot}? = Inserts[Key]
    if Known then
        return Known
    end

    local List: {Shot} = Kind == "Live" and NewLive(Name)
        or {Shots.Story("Story", "News", Number, Anchors[Number], Events[Name].After[Number])}
    Inserts[Key] = List

    return List
end

function News.GetLength(List: {Shot}): number
    local Length: number = 0
    for _, v: Shot in List do
        Length += v.Length
    end

    return Length
end

return News