--!strict
local News = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("News"))

local Kit = require(script.Parent.Parent.Kit)

type Chip = {
    Frame: Frame,
    Scale: UIScale,
    Name: TextLabel,
    Low: TextLabel,
    Icons: {[string]: Frame}
}
export type Chips = {
    List: {Chip},
    Forecast: number
}

local CloudColor: Color3 = Color3.fromRGB(206, 218, 236)
local CloudPuffs: {{number}} = {{12, 32, 24}, {24, 18, 32}, {40, 30, 24}}
local FogLines: {number} = {40, 50, 32}
local Degree: string = utf8.char(176)
local Spots: {Vector2} = {
    Vector2.new(1226, 342),
    Vector2.new(1172, 196),
    Vector2.new(728, 316),
    Vector2.new(756, 456),
    Vector2.new(726, 186)
}

local Icons: {[string]: (Parent: Instance) -> ()} = {
    Snow = function(Parent: Instance)
        Kit.Flake(Parent, 36, 36, 46, Kit.Colors.Ice, 2)
    end,
    Clear = function(Parent: Instance)
        Kit.Glow(Parent, 36, 36, 30, Kit.Colors.Amber, 0.8, 1)
        Kit.Round(Kit.Frame(Parent, 21, 21, 30, 30, Kit.Colors.Amber, 2), 15)
    end,
    Cloud = function(Parent: Instance)
        for _, v: {number} in CloudPuffs do
            Kit.Round(Kit.Frame(Parent, v[1], v[2], v[3], v[3], CloudColor, 2), v[3] / 2)
        end

        Kit.Round(Kit.Frame(Parent, 16, 38, 44, 18, CloudColor, 2), 9)
    end,
    Fog = function(Parent: Instance)
        for Index: number, v: number in FogLines do
            Kit.Round(Kit.Frame(Parent, 12 + Index % 2 * 6, 8 + Index * 14, v, 7, Kit.Colors.Ice, 2), 3)
        end
    end
}

local Chips = {}

local function AddChip(Parent: Instance, Spot: Vector2): Chip
    local Frame: Frame = Kit.Frame(Parent, Spot.X, Spot.Y, 268, 84, Kit.Colors.Night, 6)
    Frame.AnchorPoint = Vector2.new(0.5, 0.5)
    Frame.BackgroundTransparency = 0.08
    Frame.Visible = false
    Kit.Round(Frame, 14)
    Kit.Make(Instance.new("UIStroke"), Frame, {Color = Kit.Colors.Ice, Thickness = 3, Transparency = 0.3})

    local Chip: Chip = {
        Frame = Frame,
        Scale = Kit.Make(Instance.new("UIScale"), Frame, {Scale = 1}),
        Name = Kit.Text(Frame, 82, 6, 184, 34, 29, Kit.Fonts.Body, Kit.Colors.Ice, 2),
        Low = Kit.Text(Frame, 82, 34, 184, 48, 46, Kit.Fonts.Narrow, Kit.Colors.White, 2),
        Icons = {}
    }
    for Name: string, Draw: (Parent: Instance) -> () in Icons do
        Chip.Icons[Name] = Kit.Frame(Frame, 4, 6, 72, 72, nil, 2)
        Draw(Chip.Icons[Name])
    end

    return Chip
end

function Chips.New(Parent: Instance): Chips
    local List: {Chip} = {}
    for Index: number, v: Vector2 in Spots do
        List[Index] = AddChip(Parent, v)
    end

    return {List = List, Forecast = 0}
end

local function Change(Self: Chips, Index: number): ()
    Self.Forecast = Index
    for Number: number, v: Chip in Self.List do
        local Place: News.Place = News.Forecasts[Index].Places[Number]
        local Icon: string = Icons[Place.Sky] and Place.Sky or "Fog"
        v.Name.Text = Place.Name
        v.Low.Text = `{Place.Low} {Degree}C`
        for Name: string, Object: Frame in v.Icons do
            Object.Visible = Name == Icon
        end
    end
end

function Chips.Draw(Self: Chips, Shown: number, Elapsed: number): ()
    if Self.Forecast ~= Shown then
        Change(Self, Shown)
    end

    for Number: number, v: Chip in Self.List do
        local Alpha: number = (Elapsed - 1.4 - Number * 0.5) / 0.4
        if v.Frame.Visible ~= (Alpha > 0) then
            v.Frame.Visible = Alpha > 0
        end

        local Scale: number = Alpha > 0 and math.max(Kit.Pop(Alpha), 0.01) or 1
        if v.Scale.Scale ~= Scale then
            v.Scale.Scale = Scale
        end
    end
end

return Chips