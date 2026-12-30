local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Strings = require("@finalUNC/Window/Widgets/Strings")
local Theme = require("@finalUNC/Window/Theme")
local WindowTypes = require("@finalUNC/Window/Types")

type Block = WindowTypes.Block

type Style = {
    Weight: WindowTypes.Weight,
    Size: number,
    Color: Color3,
    Back: Color3?,
    Left: number,
    Top: number,
    Bottom: number,
}

export type StyleName = "Fact" | "Limit" | "Plain" | "Row" | "Note" | "Expected" | "Got" | "Error" | "Fix"

local Blocks = {}

local Colors = Theme.Colors
local Small: number, Body: number = Theme.Small, Theme.Body
local CaptionWidth: number = 86
local Normal: WindowTypes.Weight, Loud: WindowTypes.Weight = "Body", "Strong"

local function NewStyle(
    Weight: WindowTypes.Weight,
    Size: number,
    Color: Color3,
    Back: Color3?,
    Left: number,
    Top: number,
    Bottom: number
): Style
    return {
        Weight = Weight,
        Size = Size,
        Color = Color,
        Back = Back,
        Left = Left,
        Top = Top,
        Bottom = Bottom,
    }
end

local Styles: { [StyleName]: Style } = {
    Fact = NewStyle("Body", Small, Colors.Text, nil, CaptionWidth, 0, 1),
    Limit = NewStyle("Body", Small, Colors.Muted, nil, CaptionWidth, 0, 1),
    Plain = NewStyle("Body", Small, Colors.Muted, nil, 24, 0, 0),
    Row = NewStyle("Body", Small, Colors.Text, nil, 110, 0, 1),
    Note = NewStyle("Body", Small, Colors.Muted, nil, 110, 2, 0),
    Expected = NewStyle("Code", Small, Colors.Text, Colors.GreenBack, 110, 7, 7),
    Got = NewStyle("Code", Small, Colors.Text, Colors.RedBack, 110, 7, 7),
    Error = NewStyle("Code", Small, Colors.Text, Colors.Base, 110, 7, 7),
    Fix = NewStyle("Medium", Body, Colors.Text, Colors.AccentBack, 24, 34, 12),
}

function Blocks.New(Parent: Instance, Order: number): Block
    local Value: TextLabel = Objects.Paragraph(Parent, "Body", Small, Order, Colors.Text)

    Layout.Round(Value, 6)

    return {
        Value = Value,
        Space = Layout.Pad(Value, 0, 0, 0, 0),
        Caption = Objects.Text(Value, "Body", Small, {}),
        Sign = Objects.Text(Value, "Code", Small, {}),
    }
end

function Blocks.Set(Block: Block, Name: StyleName, Caption: string, Value: unknown): ()
    local Style: Style, IsFix: boolean = Styles[Name], Name == "Fix"
    local Object: TextLabel, Space: UIPadding = Block.Value, Block.Space

    Object.Text = Strings.Plain(Value)
    Object.TextSize = Style.Size
    Object.TextColor3 = Style.Color
    Object.BackgroundColor3 = Style.Back or Colors.Base
    Object.BackgroundTransparency = Style.Back and 0 or 1
    Object.Visible = true
    Space.PaddingLeft = UDim.new(0, Style.Left)
    Space.PaddingRight = UDim.new(0, 14)
    Space.PaddingTop = UDim.new(0, Style.Top)
    Space.PaddingBottom = UDim.new(0, Style.Bottom)
    Block.Caption.Text = Caption
    Block.Caption.TextColor3 = IsFix and Colors.AccentText or Colors.Muted
    Block.Sign.Text = Name == "Expected" and "+" or Name == "Got" and "-" or ""
    Block.Sign.TextColor3 = Name == "Got" and Colors.Red or Colors.Green
    Objects.SetFont(Object, Style.Weight)
    Objects.SetFont(Block.Caption, IsFix and Loud or Normal)

    if IsFix then
        Layout.Place(Block.Caption, 0, -24, 300, 18)
    else
        Layout.Place(Block.Caption, -CaptionWidth, 0, CaptionWidth - 2, Small)
    end

    Layout.Place(Block.Sign, -101, 0, 14, Small)
end

return Blocks
