--!strict
local Kit = require(script.Parent.Parent.Kit)

type Item = {
    Label: TextLabel,
    Start: number,
    Width: number
}
export type Ticker = {
    Strip: Frame,
    Items: {Item},
    Late: {Item},
    Latest: string,
    Settle: number,
    Total: number
}

local Height: number = 68
local Speed: number = 110
local BadgeWidth: number = 232
local Gap: number = 90
local LateCount: number = 4
local LateGap: number = 3
local SettleDraws: number = 3

local Ticker = {}

local function AddItem(Strip: Frame, Text: string): Item
    local Label: TextLabel = Kit.Text(Strip, 0, 0, 0, Height, 40, Kit.Fonts.Body, Kit.Colors.Night, 1)
    Label.AutomaticSize = Enum.AutomaticSize.X
    Label.Text = Text
    Kit.Flake(Label, -30, Height / 2, 28, Kit.Colors.Red, 1)

    return {Label = Label, Start = 0, Width = 0}
end

function Ticker.New(Parent: Instance, Texts: {string}): Ticker
    local Strip: Frame = Kit.Frame(Parent, 0, Kit.Height - Height, Kit.Width, Height, Color3.fromRGB(236, 242, 250), 3)
    local Items: {Item}, Late: {Item} = {}, {}
    for Index: number, v: string in Texts do
        Items[Index] = AddItem(Strip, v)
    end

    for Index = 1, LateCount do
        Late[Index] = AddItem(Strip, "")
        Late[Index].Label.Visible = false
    end

    local Badge: Frame = Kit.Frame(Strip, 0, 0, BadgeWidth, Height, Kit.Colors.Amber, 4)
    local Name: TextLabel = Kit.Text(Badge, 0, 0, BadgeWidth, Height, 42, Kit.Fonts.Narrow, Kit.Colors.Night, 1)
    Name.Text = "SNOW WIRE"
    Name.TextXAlignment = Enum.TextXAlignment.Center

    return {Strip = Strip, Items = Items, Late = Late, Latest = "", Settle = 0, Total = 0}
end

function Ticker.Renew(Self: Ticker, Latest: {string}): ()
    local Key: string = table.concat(Latest)
    if Self.Latest == Key then
        return
    end

    Self.Latest, Self.Settle, Self.Total = Key, SettleDraws, 0
    for Index: number, v: string in Latest do
        local Item: Item = Self.Late[Index]
        Item.Label.Text, Item.Label.Visible = v, true
        if not table.find(Self.Items, Item) then
            table.insert(Self.Items, math.min(Index * LateGap, #Self.Items), Item)
        end
    end
end

local function Measure(Self: Ticker): boolean
    local Position: number, Whole: number = 0, Self.Strip.AbsoluteSize.X
    for _, v: Item in Self.Items do
        local Width: number = v.Label.AbsoluteSize.X * Kit.Width / math.max(Whole, 1)
        if Width < 1 then
            return false
        end

        v.Start, v.Width = Position, Width
        Position += Width + Gap
    end

    Self.Total = Position

    return true
end

function Ticker.Draw(Self: Ticker, Shown: boolean, Time: number): ()
    if not Kit.Show(Self.Strip, Shown) then
        return
    end

    Self.Settle = math.max(Self.Settle - 1, 0)
    if Self.Settle > 0 or Self.Total == 0 and not Measure(Self) then
        return
    end

    local Shift: number = Time * Speed % Self.Total
    for _, v: Item in Self.Items do
        local X: number = v.Start - Shift
        if X < BadgeWidth - v.Width - Gap then
            X += Self.Total
        end

        if Kit.Show(v.Label, X < Kit.Width + 60) then
            v.Label.Position = UDim2.fromOffset(X, 0)
        end
    end
end

return Ticker