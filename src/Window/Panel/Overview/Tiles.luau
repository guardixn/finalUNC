local Bars = require("@finalUNC/Window/Widgets/Bars")
local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Catalog = require("@finalUNC/Window/Catalog")
local Icons = require("@finalUNC/Window/Widgets/Icons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Strings = require("@finalUNC/Window/Widgets/Strings")
local Theme = require("@finalUNC/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type CardParts = WindowTypes.CardParts
type Group = WindowTypes.Group
type Place = WindowTypes.Place
type RowParts = WindowTypes.RowParts
type View = WindowTypes.View

local Tiles = {}

local Colors = Theme.Colors
local Small: number = Theme.Small
local Inset: number = 8
local BarHeight: number = 5

function Tiles.NewHeading(_: View, Parent: ScrollingFrame): WindowTypes.Widget<TextLabel>
    local Object: TextLabel = Objects.Text(Parent, "Medium", Small, {
        TextColor3 = Colors.Muted,
        TextYAlignment = Enum.TextYAlignment.Bottom,
    })

    return {
        Object = Object,
        Parts = Object,
    }
end

function Tiles.DrawHeading(_: View, Widget: WindowTypes.Widget<TextLabel>, Item: Place): ()
    Widget.Parts.Text = Item.Title or ""
    Layout.Place(Widget.Object, Item.X, Item.Y, Item.Width, Item.Height - 8)
end

function Tiles.NewCard(_: View, Parent: ScrollingFrame): WindowTypes.Widget<CardParts>
    local Object: Frame = Objects.Box(Parent, {
        BackgroundColor3 = Colors.Card,
    })

    Layout.Round(Object, 6)

    return {
        Object = Object,
        Parts = {
            Name = Objects.Text(Object, "Strong", Small, {
                Position = UDim2.fromOffset(Inset + 2, 8),
                Size = UDim2.new(1, -80, 0, 20),
            }),
            Count = Objects.Text(Object, "Body", Small, {
                TextColor3 = Colors.Muted,
                TextXAlignment = Enum.TextXAlignment.Right,
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -Inset - 2, 0, 8),
                Size = UDim2.fromOffset(64, 20),
            }),
            Bar = Bars.New(Object, {
                Position = UDim2.fromOffset(Inset + 2, 33),
                Size = UDim2.new(1, -Inset * 2 - 4, 0, BarHeight),
            }),
        },
    }
end

function Tiles.DrawCard(_: View, Widget: WindowTypes.Widget<CardParts>, Item: Place): ()
    local Group: Group? = Item.Group

    if not Group then
        return
    end

    local Counts: Types.Counts, Total: number = Group.Counts, #Group.Sorted
    local Finished: number = Total - (Counts.Waiting or 0) - (Counts.Running or 0)
    local Shares: { WindowTypes.Share } = Bars.SharesOf(Counts)

    if Finished < Total then
        Shares = {
            {
                Color = Colors.Accent,
                Count = Finished,
            },
        }
    end

    Widget.Parts.Name.Text = Strings.Line(Group.Name)
    Widget.Parts.Count.Text = `{Counts.Working or 0}/{Total}`
    Layout.Place(Widget.Object, Item.X, Item.Y, Item.Width, Item.Height)
    Bars.Fill(Widget.Parts.Bar, Item.Width - Inset * 2 - 4, BarHeight, Total, Shares)
end

function Tiles.NewRow(View: View, Parent: ScrollingFrame): WindowTypes.Widget<RowParts>
    local New: WindowTypes.Widget<RowParts>? = nil
    local Button: TextButton = Buttons.New(View, Parent, {
        BackgroundColor3 = Colors.Border,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 2,
    }, function(): ()
        local Item: Place? = New and New.Item

        if Item and Item.Record then
            View:Select(Item.Record)
        end
    end)

    Objects.SetFont(Button, "Body")
    Layout.Round(Button, 4)
    Layout.Pad(Button, 22, 0, 0, 0)
    View:Listen(Button.MouseEnter, function(): ()
        Button.BackgroundTransparency = 0
    end)
    View:Listen(Button.MouseLeave, function(): ()
        Button.BackgroundTransparency = 1
    end)

    local Widget: WindowTypes.Widget<RowParts> = {
        Object = Button,
        Parts = {
            Button = Button,
            Icon = Icons.New(Button),
        },
    }

    New = Widget

    return Widget
end

function Tiles.DrawRow(View: View, Widget: WindowTypes.Widget<RowParts>, Item: Place): ()
    local Record: Types.Record?, Button: TextButton = Item.Record, Widget.Parts.Button

    if not Record then
        return
    end

    local State: Types.Status = View.Catalog.Known[Record]
    local IsLoud: boolean = State == "Running" or Catalog.IsFailure(Record)

    Button.Text = Strings.Line(Record.Name)
    Button.TextColor3 = IsLoud and Colors.Text or Colors.Muted
    Button.BackgroundTransparency = 1
    Layout.Place(Button, Item.X, Item.Y, Item.Width, Item.Height)
    Icons.Draw(Widget.Parts.Icon, State, -20, math.floor(Item.Height / 2) - 7)
end

return Tiles
