--!strict
local Kit = require(script.Parent.Parent.Kit)

export type Style = {
    Strip: ColorSequence,
    Tag: Color3,
    Ink: Color3
}
export type Bar = {
    Frame: Frame,
    Shade: UIGradient,
    Tag: TextLabel,
    Headline: TextLabel,
    Words: TextLabel
}

local Height: number = 196
local HeadHeight: number = 70
local Calm: Style =
    {Strip = ColorSequence.new(Kit.Colors.Blue, Kit.Colors.Navy), Tag = Kit.Colors.Red, Ink = Kit.Colors.White}
local Urgent: Style = {
    Strip = ColorSequence.new(Kit.Colors.Red, Color3.fromRGB(122, 14, 26)),
    Tag = Kit.Colors.White,
    Ink = Kit.Colors.Red
}

local Bar = {Calm = Calm, Urgent = Urgent}

local function AddWords(Frame: Frame): TextLabel
    local Speech: Frame = Kit.Frame(Frame, 0, HeadHeight, Kit.Width, Height - HeadHeight, Kit.Colors.Night, 1)
    Speech.BackgroundTransparency = 0.1
    Kit.Frame(Speech, 34, 18, 7, Height - 106, Kit.Colors.Amber, 2)

    local Words: TextLabel =
        Kit.Text(Speech, 64, 0, Kit.Width - 110, Height - HeadHeight, 48, Kit.Fonts.Body, Kit.Colors.White, 2)
    Words.TextWrapped = true
    Words.LineHeight = 1.06

    return Words
end

function Bar.New(Parent: Instance): Bar
    local Frame: Frame = Kit.Frame(Parent, 0, Kit.Rows, Kit.Width, Height, nil, 1)
    local Strip: Frame = Kit.Frame(Frame, 0, 0, Kit.Width, HeadHeight, Kit.Colors.White, 2)
    local Shade: UIGradient = Kit.Shade(Strip, Kit.Colors.Blue, Kit.Colors.Navy, 0)
    Kit.Frame(Frame, 0, -5, Kit.Width, 5, Kit.Colors.Ice, 2)
    Kit.Make(Instance.new("UIListLayout"), Strip, {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 26)
    })

    local Tag: TextLabel = Kit.Pill(Strip, 0, 0, HeadHeight, 46, Kit.Colors.Red, Kit.Colors.White)
    Tag.LayoutOrder = 1
    local Headline: TextLabel = Kit.Text(Strip, 0, 0, 1000, HeadHeight, 54, Kit.Fonts.Narrow, Kit.Colors.White)
    Headline.LayoutOrder = 2

    return {Frame = Frame, Shade = Shade, Tag = Tag, Headline = Headline, Words = AddWords(Frame)}
end

function Bar.Draw(Self: Bar, Shown: number, Tag: string, Title: string, Subtitle: string, Style: Style): ()
    if not Kit.Show(Self.Frame, Shown > 0.01) then
        return
    end

    Kit.Move(Self.Frame, 0, Kit.Rows + (1 - Shown) * (Height + 20))
    if Self.Headline.Text ~= Title then
        Self.Headline.Text = Title
        Self.Shade.Color = Style.Strip
        Self.Tag.BackgroundColor3 = Style.Tag
        Self.Tag.TextColor3 = Style.Ink
    end

    Kit.Write(Self.Tag, Tag)
    Kit.Write(Self.Words, Subtitle)
end

return Bar