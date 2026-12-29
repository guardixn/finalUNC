--!strict
local Players: Players = game:GetService("Players")
local ReplicatedFirst: ReplicatedFirst = game:GetService("ReplicatedFirst")

local Make = require(script.Parent.Parent.Core.Make)
local Mark = require(ReplicatedFirst:WaitForChild("Loading"):WaitForChild("Mark"))
local Results = require(script.Parent.Results)
local Widgets = require(script.Parent.Widgets)

export type Status = {
    Name: string,
    Meaning: string
}
type Report = {
    Page: Frame,
    Score: TextLabel,
    Level: Frame,
    Counts: {TextLabel},
    Shown: Results.Results?
}
export type Screen = {
    State: TextLabel,
    Guide: Frame,
    Report: Report,
    Uptime: TextLabel,
    Players: TextLabel,
    Rate: TextLabel,
    Tip: TextLabel,
    Cursor: TextLabel,
    TipIndex: number,
    Band: Frame,
    Seconds: number
}

local Width: number = 1000
local Height: number = 720
local Bright: Color3 = Color3.fromRGB(150, 255, 184)
local Plain: Color3 = Color3.fromRGB(94, 214, 132)
local Dim: Color3 = Color3.fromRGB(44, 112, 68)
local Dark: Color3 = Color3.fromRGB(5, 18, 11)
local RunLine: string = `loadstring(readfile("finalUNC.luau"))()`
local TypeSpeed: number = 26
local TipTime: number = 5
local TipLeft: number = 32
local TipTop: number = 628
local MarkScale: number = 4.4
local Statuses: {Status} = {
    {Name = "Working", Meaning = "every check passed"},
    {Name = "Partial", Meaning = "works, an edge case failed"},
    {Name = "Broken", Meaning = "a core check failed"},
    {Name = "Missing", Meaning = "not in this executor"},
    {Name = "Skipped", Meaning = "this game cannot check it"}
}

local Tips: {string} = {}
local Screen = {Width = Width, Height = Height, Names = {} :: {string}}

for Index: number, v: Status in Statuses do
    Tips[Index] = `> {v.Name}: {v.Meaning}`
    Screen.Names[Index] = v.Name
end

local function AddTube(Gui: Instance): (Frame, TextLabel)
    local Tube: Frame = Widgets.Box(Gui, 0, 0, Width, Height, Dark)
    Make(Instance.new("UIGradient"), Tube, {
        Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 150, 130)),
        Rotation = 90
    })

    Widgets.Box(Tube, 28, 28, Width - 56, 116, Plain)
    Widgets.Label(Tube, 50, 26, 640, 100, Dark, "finalUNC")
    local State: TextLabel = Widgets.Label(Tube, 620, 54, 334, 54, Dark, "READY")
    State.TextXAlignment = Enum.TextXAlignment.Right

    return Tube, State
end

local function AddGuide(Tube: Frame): Frame
    local Guide: Frame = Widgets.Page(Tube)
    Widgets.Label(Guide, 32, 164, 940, 50, Bright, "TEST YOUR EXECUTOR")
    Widgets.Label(Guide, 32, 228, 940, 40, Plain, "1  put the file in workspace")
    Widgets.Label(Guide, 32, 280, 940, 40, Plain, "2  run this line:")
    Mark.New(Guide, MarkScale, Plain, Bright).Position = UDim2.fromOffset(Width - 34 - Mark.Size.X * MarkScale, 170)
    Widgets.Label(Widgets.Box(Guide, 28, 340, Width - 56, 68, Dim), 12, 9, 930, 39, Bright, RunLine)

    return Guide
end

local function AddReport(Tube: Frame): Report
    local Page: Frame = Widgets.Page(Tube)
    Page.Visible = false
    Widgets.Label(Page, 32, 160, 300, 50, Plain, "SCORE")

    local Score: TextLabel = Widgets.Label(Page, 968, 136, 600, 100, Bright, "")
    Score.AnchorPoint = Vector2.new(1, 0)
    Score.TextXAlignment = Enum.TextXAlignment.Right
    Make(Instance.new("UIScale"), Score, {Scale = 1.15})

    local Meter: Frame = Widgets.Box(Page, 32, 274, Width - 64, 26, Dim)
    local Report: Report = {
        Page = Page,
        Score = Score,
        Level = Widgets.Box(Meter, 0, 0, 0, 26, Bright),
        Counts = {},
        Shown = nil
    }

    for Index: number, v: Status in Statuses do
        local X: number = 32 + (Index - 1) * 190
        Widgets.Label(Page, X, 316, 190, 34, Plain, string.upper(v.Name))
        Report.Counts[Index] = Widgets.Label(Page, X, 354, 190, 60, Bright, "")
    end

    return Report
end

local function AddValue(Tube: Frame, X: number, Wide: number, Name: string): TextLabel
    Widgets.Box(Tube, X, 438, Wide, 4, Dim)
    Widgets.Label(Tube, X, 450, 300, 36, Plain, Name)

    return Widgets.Label(Tube, X, 490, 400, 76, Bright, "")
end

local function AddLines(Tube: Frame): Frame
    for Y = 0, Height, 9 do
        Widgets.Box(Tube, 0, Y, Width, 3, Color3.new(0, 0, 0)).BackgroundTransparency = 0.78
    end

    local Band: Frame = Widgets.Box(Tube, 0, 0, Width, 150, Bright)
    Make(Instance.new("UIGradient"), Band, {Rotation = 90, Transparency = NumberSequence.new(1, 0.93)})

    return Band
end

function Screen.New(Gui: Instance): Screen
    local Tube: Frame, State: TextLabel = AddTube(Gui)
    local Result: Screen = {
        State = State,
        Guide = AddGuide(Tube),
        Report = AddReport(Tube),
        Uptime = AddValue(Tube, 32, 380, "UPTIME"),
        Players = AddValue(Tube, 440, 270, "PLAYERS"),
        Rate = AddValue(Tube, 740, 228, "FPS"),
        Tip = Widgets.Label(Tube, TipLeft, TipTop, 940, 40, Plain, ""),
        Cursor = Widgets.Label(Tube, TipLeft, TipTop, 40, 40, Plain, "_"),
        TipIndex = 0,
        Band = AddLines(Tube),
        Seconds = -1
    }

    Widgets.Box(Tube, 28, 602, Width - 56, 4, Dim)

    return Result
end

function Screen.Tick(Self: Screen, Uptime: number, Rate: number, Found: Results.Results?): ()
    local Seconds: number = math.max(math.floor(Uptime), 0)
    if Self.Seconds ~= Seconds then
        Self.Seconds = Seconds
        Widgets.Write(Self.Uptime, string.format("%02d:%02d:%02d", Seconds // 3600, Seconds // 60 % 60, Seconds % 60))
        Widgets.Write(Self.Players, `{#Players:GetPlayers()}/{Players.MaxPlayers}`)
        Widgets.Write(Self.Rate, tostring(math.round(Rate)))
    end

    local Report: Report = Self.Report
    if Report.Shown == Found then
        return
    end

    Report.Shown = Found
    Self.Guide.Visible, Report.Page.Visible = Found == nil, Found ~= nil
    if not Found then
        return
    end

    Widgets.Write(Report.Score, string.format("%.1f%%", Found.Score))
    Report.Level.Size = UDim2.new(Found.Score / 100, 0, 1, 0)
    for Index: number, v: TextLabel in Report.Counts do
        Widgets.Write(v, tostring(math.round(Found.Counts[Index])))
    end
end

function Screen.Draw(Self: Screen, Time: number): ()
    local Index: number = math.floor(Time / TipTime) % #Tips + 1
    if Self.TipIndex ~= Index then
        Self.TipIndex = Index
        Self.Tip.Text = Tips[Index]
    end

    local Typed: number = math.min(math.floor(Time % TipTime * TypeSpeed), #Tips[Index])
    if Self.Tip.MaxVisibleGraphemes ~= Typed then
        Self.Tip.MaxVisibleGraphemes = Typed
        Self.Cursor.Position = UDim2.fromOffset(TipLeft + Self.Tip.TextBounds.X * Typed / #Tips[Index], TipTop)
    end

    Self.Cursor.Visible = Time % 0.8 < 0.45

    Widgets.Write(Self.State, Self.Report.Shown and "DONE" or Time % 1.6 < 1 and "READY" or "")
    Self.Band.Position = UDim2.fromOffset(0, Time * 120 % (Height + 400) - 200)
end

return Screen