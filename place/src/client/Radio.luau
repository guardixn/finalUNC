--!strict
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService: TweenService = game:GetService("TweenService")

local Dial = require(script:WaitForChild("Dial"))
local Make = require(script.Parent.Core.Make)
local Panel = require(script:WaitForChild("Panel"))
local Schedule = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Schedule"))
local Speaker = require(script:WaitForChild("Speaker"))
local Stations = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stations"))
local Types = require(script.Parent.Core.Types)
local View = require(script.Parent.Core.View)

type Radio = {
    Body: BasePart,
    Speaker: Speaker.Speaker,
    Dial: Dial.Dial,
    Panel: Panel.Panel,
    Station: number,
    Changed: number,
    Shown: Stations.Item?,
    ShownEnd: boolean
}

local Rate: number = 7
local TuneTime: number = 0.9
local EndTime: number = 12
local GuestLevel: number = 3.4

local Guest: Stations.Item?, GuestStart: number, Current: Radio? = nil, 0, nil

local Radio = {}

function Radio.Invite(Song: Stations.Song, Start: number): ()
    Guest, GuestStart = {Start = 0, Length = Song.Length, Song = Song}, Start
end

function Radio.Dismiss(): ()
    Guest = nil
end

function Radio.GetPosition(): number?
    if not Current or not Current.Speaker.Music.IsPlaying or Current.Speaker.Playing ~= Guest then
        return nil
    end

    return Current.Speaker.Music.TimePosition
end

local function GetNext(Station: number): number
    return Station % #Stations.List + 1
end

local function AddControl(Self: Radio, Knob: BasePart): ()
    local Home: CFrame = Knob.CFrame
    local Prompt: ProximityPrompt = Make(Instance.new("ProximityPrompt"), Self.Body, {
        Name = "Station",
        ObjectText = "Radio",
        KeyboardKeyCode = Enum.KeyCode.E,
        GamepadKeyCode = Enum.KeyCode.ButtonX,
        HoldDuration = 0,
        MaxActivationDistance = 9,
        RequiresLineOfSight = false,
        UIOffset = Vector2.new(0, -64)
    })

    local function Describe(): ()
        local Next: Stations.Station = Stations.List[GetNext(Self.Station)]
        Prompt.ActionText = `Next station: {Next.Name} {Next.Number}`
    end

    Prompt.Triggered:Connect(function()
        Self.Station, Self.Changed = GetNext(Self.Station), os.clock()
        Speaker.Tune(Self.Speaker)
        Dial.Turn(Self.Dial, Self.Station, TuneTime)
        TweenService:Create(Knob, TweenInfo.new(TuneTime), {CFrame = Home * CFrame.Angles(0, Self.Station * 1.2, 0)})
            :Play()
        Describe()
    end)
    Describe()
end

local function Write(Self: Radio, Item: Stations.Item, Next: Stations.Item, Left: number): ()
    local Song: Stations.Song? = Item.Song
    local Ends: boolean = Song ~= nil and Next.Talk ~= nil and Left < EndTime
    if Self.Shown == Item and Self.ShownEnd == Ends then
        return
    end

    local Current: Stations.Station = Stations.List[Self.Station]
    Self.Shown, Self.ShownEnd = Item, Ends
    if not Song then
        Panel.Write(Self.Panel, `{Current.Host} on {Current.Name}`, Item.Talk or "")
        return
    end

    Panel.Write(
        Self.Panel,
        `{Current.Name} {Current.Number}`,
        Ends and `{Song.Title}\nNext: {Current.Host}` or `{Song.Title}\n{Song.Artist}`
    )
end

local function Update(Self: Radio): ()
    local Distance: number, Tuning: boolean = View.Distance(Self.Body.Position), os.clock() - Self.Changed < TuneTime
    if Distance > Speaker.HearDistance then
        Speaker.Stop(Self.Speaker)
        return
    end

    Dial.Glow(Self.Dial, Tuning and math.random() * 0.5 or 0.9 + math.sin(os.clock() * 2.2) * 0.1)
    if Tuning then
        Self.Shown = nil
        Panel.Write(Self.Panel, "...", "")
        return
    end

    Speaker.SetLevel(Self.Speaker, Guest and GuestLevel or 1)
    if Guest then
        Speaker.Play(Self.Speaker, Guest, Schedule.Now() - GuestStart, "")
        Self.Shown = nil
        Panel.Write(Self.Panel, "The lamps chose this song", Guest.Song and Guest.Song.Title or "")
        return
    end

    local Item: Stations.Item, Elapsed: number, Next: Stations.Item = Schedule.Song(Self.Station, Schedule.Now())
    Speaker.Play(Self.Speaker, Item, Elapsed, Stations.List[Self.Station].Voice)
    if Distance < Panel.ReadDistance then
        Write(Self, Item, Next, Item.Length - Elapsed)
    end
end

function Radio.Start(Context: Types.Context): ()
    local Model: Instance = Context.Folder("Furniture"):WaitForChild("Shelves"):WaitForChild("Radio")
    local Body: BasePart = Model:WaitForChild("Body") :: BasePart
    local Display: BasePart = Model:WaitForChild("Display") :: BasePart
    local Self: Radio = {
        Body = Body,
        Speaker = Speaker.New(Body),
        Dial = Dial.New(Display, Model:WaitForChild("Needle") :: BasePart, 1),
        Panel = Panel.New(Body),
        Station = 1,
        Changed = -10,
        Shown = nil,
        ShownEnd = false
    }

    Current = Self
    AddControl(Self, Model:WaitForChild("TuneKnob") :: BasePart)
    Context.Every("Radio", Rate, function()
        Update(Self)
    end)
end

return Radio