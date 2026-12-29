--!strict
local Kit = require(script.Parent.Parent.Kit)

export type Top = {
    Bug: Frame,
    Flake: Frame,
    Live: Frame,
    Dot: Frame,
    Clock: Frame,
    Digits: TextLabel,
    Place: TextLabel,
    Minute: number
}

local ClockWidth: number = 178

local Top = {}

local function AddBug(Parent: Instance): (Frame, Frame)
    local Bug: Frame = Kit.Frame(Parent, 40, 34, 392, 66, Kit.Colors.Night, 4)
    Bug.BackgroundTransparency = 0.12
    Kit.Round(Bug, 10)

    local Name: TextLabel = Kit.Text(Bug, 72, 0, 320, 66, 42, Kit.Fonts.Narrow, Kit.Colors.White, 2)
    Name.RichText = true
    Name.Text = `SNOWFALL <font color="#FFBA58">NEWS</font>`

    return Bug, Kit.Flake(Bug, 38, 33, 44, Kit.Colors.Ice, 2)
end

local function AddLive(Parent: Instance): (Frame, Frame)
    local Live: Frame = Kit.Frame(Parent, 446, 34, 126, 66, Kit.Colors.Red, 4)
    Kit.Round(Live, 10)
    local Dot: Frame = Kit.Frame(Live, 16, 24, 18, 18, Kit.Colors.White, 2)
    Kit.Round(Dot, 9)
    Kit.Text(Live, 44, 0, 80, 66, 42, Kit.Fonts.Narrow, Kit.Colors.White, 2).Text = "LIVE"

    return Live, Dot
end

function Top.New(Parent: Instance): Top
    local Bug: Frame, Flake: Frame = AddBug(Parent)
    local Live: Frame, Dot: Frame = AddLive(Parent)
    local Clock: Frame = Kit.Frame(Parent, Kit.Width - 40 - ClockWidth, 34, ClockWidth, 66, Kit.Colors.Night, 4)
    Clock.BackgroundTransparency = 0.12
    Kit.Round(Clock, 10)
    local Digits: TextLabel = Kit.Text(Clock, 0, 0, ClockWidth, 66, 50, Kit.Fonts.Narrow, Kit.Colors.White, 2)
    Digits.TextXAlignment = Enum.TextXAlignment.Center

    return {
        Bug = Bug,
        Flake = Flake,
        Live = Live,
        Dot = Dot,
        Clock = Clock,
        Digits = Digits,
        Place = Kit.Pill(Parent, 40, 112, 56, 38, Kit.Colors.Amber, Kit.Colors.Night, 4),
        Minute = -1
    }
end

function Top.Draw(Self: Top, Shown: boolean, Time: number, Where: string, IsLive: boolean): ()
    Kit.Show(Self.Clock, Shown)
    Kit.Show(Self.Live, Shown and IsLive)
    Kit.Show(Self.Place, Shown and Where ~= "")
    if not Kit.Show(Self.Bug, Shown) then
        return
    end

    Kit.Write(Self.Place, Where)
    Self.Flake.Rotation = Time * 24 % 360

    local Dim: number = Time % 1.2 < 0.7 and 0 or 0.7
    if Self.Dot.BackgroundTransparency ~= Dim then
        Self.Dot.BackgroundTransparency = Dim
    end

    local Minute: number = os.time() // 60
    if Self.Minute ~= Minute then
        Self.Minute = Minute
        Self.Digits.Text = os.date("%H:%M") :: string
    end
end

return Top