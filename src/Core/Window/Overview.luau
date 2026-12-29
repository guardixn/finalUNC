local Catalog = require("@finalUNC/Core/Window/Catalog")
local Theme = require("@finalUNC/Core/Window/Theme")
local Types = require("@finalUNC/Types")
local Widgets = require("@finalUNC/Core/Window/Widgets")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type CardParts = WindowTypes.CardParts
type Group = WindowTypes.Group
type Place = WindowTypes.Place
type RowParts = WindowTypes.RowParts
type View = WindowTypes.View

type Card = {
    Group: Group,
    Records: { Types.Record },
    NameSpan: number,
    Span: number,
    Lanes: number,
    X: number,
    Y: number,
    Width: number,
    Height: number,
}

local Overview = {}

local Colors = Theme.Colors
local Small: number = Theme.Small
local Edge: number, Gap: number, Inset: number = 12, 8, 8
local HeadingHeight: number, CardHead: number, CardFoot: number = 36, 46, 8
local ColumnLeast: number, RowExtra: number = 205, 22
local BarHeight: number = 5
local Spare: number = 60

local function NewHeading(_: View, Parent: ScrollingFrame): WindowTypes.Widget<TextLabel>
    local Object: TextLabel = Widgets.Text(Parent, "Medium", Small, {
        TextColor3 = Colors.Muted,
        TextYAlignment = Enum.TextYAlignment.Bottom,
    })

    return {
        Object = Object,
        Parts = Object,
    }
end

local function DrawHeading(_: View, Widget: WindowTypes.Widget<TextLabel>, Item: Place): ()
    Widget.Parts.Text = Item.Title or ""
    Widgets.Place(Widget.Object, Item.X, Item.Y, Item.Width, Item.Height - 8)
end

local function NewCard(_: View, Parent: ScrollingFrame): WindowTypes.Widget<CardParts>
    local Object: Frame = Widgets.Box(Parent, {
        BackgroundColor3 = Colors.Card,
    })

    Widgets.Round(Object, 6)

    return {
        Object = Object,
        Parts = {
            Name = Widgets.Text(Object, "Strong", Small, {
                Position = UDim2.fromOffset(Inset + 2, 8),
                Size = UDim2.new(1, -80, 0, 20),
            }),
            Count = Widgets.Text(Object, "Body", Small, {
                TextColor3 = Colors.Muted,
                TextXAlignment = Enum.TextXAlignment.Right,
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -Inset - 2, 0, 8),
                Size = UDim2.fromOffset(64, 20),
            }),
            Bar = Widgets.NewBar(Object, {
                Position = UDim2.fromOffset(Inset + 2, 33),
                Size = UDim2.new(1, -Inset * 2 - 4, 0, BarHeight),
            }),
        },
    }
end

local function DrawCard(_: View, Widget: WindowTypes.Widget<CardParts>, Item: Place): ()
    local Group: Group? = Item.Group

    if not Group then
        return
    end

    local Counts: Types.Counts, Total: number = Group.Counts, #Group.Sorted
    local Finished: number = Total - (Counts.Waiting or 0) - (Counts.Running or 0)
    local Shares: { WindowTypes.Share } = Widgets.SharesOf(Counts)

    if Finished < Total then
        Shares = {
            {
                Color = Colors.Accent,
                Count = Finished,
            },
        }
    end

    Widget.Parts.Name.Text = Widgets.Line(Group.Name)
    Widget.Parts.Count.Text = `{Counts.Working or 0}/{Total}`
    Widgets.Place(Widget.Object, Item.X, Item.Y, Item.Width, Item.Height)
    Widgets.FillBar(Widget.Parts.Bar, Item.Width - Inset * 2 - 4, BarHeight, Total, Shares)
end

local function NewRow(View: View, Parent: ScrollingFrame): WindowTypes.Widget<RowParts>
    local New: WindowTypes.Widget<RowParts>? = nil
    local Button: TextButton = Widgets.Button(View, Parent, {
        BackgroundColor3 = Colors.Border,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 2,
    }, function(): ()
        local Item: Place? = New and New.Item

        if Item and Item.Record then
            View:Select(Item.Record)
        end
    end)

    Widgets.SetFont(Button, "Body")
    Widgets.Round(Button, 4)
    Widgets.Pad(Button, 22, 0, 0, 0)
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
            Icon = Widgets.NewIcon(Button),
        },
    }

    New = Widget

    return Widget
end

local function DrawRow(View: View, Widget: WindowTypes.Widget<RowParts>, Item: Place): ()
    local Record: Types.Record?, Button: TextButton = Item.Record, Widget.Parts.Button

    if not Record then
        return
    end

    local State: Types.Status = View.Catalog.Known[Record]
    local IsLoud: boolean = State == "Running" or Catalog.IsFailure(Record)

    Button.Text = Widgets.Line(Record.Name)
    Button.TextColor3 = IsLoud and Colors.Text or Colors.Muted
    Button.BackgroundTransparency = 1
    Widgets.Place(Button, Item.X, Item.Y, Item.Width, Item.Height)
    Widgets.DrawIcon(Widget.Parts.Icon, State, -20, math.floor(Item.Height / 2) - 7)
end

function Overview.Build(View: View, Parent: Frame): ()
    local Object: ScrollingFrame = Widgets.Scroll(Parent)

    View.Parts.Overview = {
        Object = Object,
        Headings = {
            Items = {},
            Used = {},
            Free = {},
        },
        Cards = {
            Items = {},
            Used = {},
            Free = {},
        },
        Rows = {
            Items = {},
            Used = {},
            Free = {},
        },
    }
    View:Listen(Object:GetPropertyChangedSignal("CanvasPosition"), function(): ()
        View:Guard("overview", function(): ()
            Overview.Paint(View, {}, {})
        end)
    end)
end

local function CollectCards(View: View, Section: WindowTypes.Section, ColumnWidth: number, Columns: number): { Card }
    local Cards: { Card } = {}

    for _, Group: Group in Section.Groups do
        local Records: { Types.Record }, Longest: number = {}, 0

        for _, v: Types.Record in Group.Sorted do
            if View:Matches(v) then
                Longest = math.max(Longest, Widgets.Measure(v.Name))
                table.insert(Records, v)
            end
        end

        if #Records > 0 then
            table.insert(Cards, {
                Group = Group,
                Records = Records,
                NameSpan = math.clamp(math.ceil((Longest + RowExtra + Inset + Gap) / (ColumnWidth + Gap)), 1, Columns),
                Span = 1,
                Lanes = 1,
                X = 0,
                Y = 0,
                Width = 0,
                Height = 0,
            })
        end
    end

    return Cards
end

local function StackCards(Cards: { Card }, Columns: number, ColumnWidth: number, RowHeight: number): number
    local Bottoms: { number } = table.create(Columns, 0)

    for _, v: Card in Cards do
        local Column: number, Top: number = 1, math.huge

        for First: number = 1, Columns - v.Span + 1 do
            local Lowest: number = math.max(table.unpack(Bottoms, First, First + v.Span - 1))

            if Lowest < Top then
                Column, Top = First, Lowest
            end
        end

        v.X, v.Y = Edge + (Column - 1) * (ColumnWidth + Gap), Top
        v.Width = v.Span * (ColumnWidth + Gap) - Gap
        v.Height = CardHead + math.ceil(#v.Records / v.Lanes) * RowHeight + CardFoot

        for Position: number = Column, Column + v.Span - 1 do
            Bottoms[Position] = Top + v.Height + Gap
        end
    end

    return math.max(table.unpack(Bottoms))
end

local function PackCards(Cards: { Card }, Columns: number, ColumnWidth: number, RowHeight: number): number
    local BySize: { Card } = { table.unpack(Cards) }
    local Best: number, BestHeight: number = 0, math.huge

    local function Try(Wide: number): number
        for Index: number, v: Card in BySize do
            v.Lanes = Index <= Wide and v.NameSpan * 2 <= Columns and 2 or 1
            v.Span = v.NameSpan * v.Lanes
        end

        return StackCards(Cards, Columns, ColumnWidth, RowHeight)
    end

    table.sort(BySize, function(a: Card, b: Card): boolean
        return #a.Records > #b.Records
    end)

    for Wide: number = 0, #Cards do
        local Height: number = Try(Wide)

        if Height < BestHeight then
            Best, BestHeight = Wide, Height
        end
    end

    return Try(Best)
end

local function AddRows(Rows: { Place }, Card: Card, RowHeight: number): ()
    local Width: number = math.floor((Card.Width - Inset - (Card.Lanes - 1) * Gap) / Card.Lanes)
    local Count: number = math.ceil(#Card.Records / Card.Lanes)

    for Index: number, v: Types.Record in Card.Records do
        table.insert(Rows, {
            Record = v,
            X = Card.X + Inset + math.floor((Index - 1) / Count) * (Width + Gap),
            Y = Card.Y + CardHead + (Index - 1) % Count * RowHeight,
            Width = Width,
            Height = RowHeight,
        })
    end
end

local function Release<Parts>(Pool: WindowTypes.Pool<Parts>, Item: Place): ()
    local Widget: WindowTypes.Widget<Parts> = Pool.Used[Item]

    Widget.Object.Visible = false
    Pool.Used[Item] = nil
    table.insert(Pool.Free, Widget)
end

local function Refill<Parts>(Pool: WindowTypes.Pool<Parts>, Items: { Place }): ()
    for Item: Place in Pool.Used do
        Release(Pool, Item)
    end

    Pool.Items = Items
end

function Overview.Layout(View: View): ()
    local Parts = View.Parts.Overview
    local Width: number = View.PanelWidth - Edge * 2 - 4
    local Columns: number = math.max(math.floor((Width + Gap) / (ColumnLeast + Gap)), 1)
    local ColumnWidth: number = math.floor((Width - (Columns - 1) * Gap) / Columns)
    local RowHeight: number, Y: number = View.IsTouch and 32 or 23, 0
    local Headings: { Place }, Cards: { Place }, Rows: { Place } = {}, {}, {}

    if not Parts then
        return
    end

    for _, Section: WindowTypes.Section in View.Catalog.Sections do
        local Own: { Card } = CollectCards(View, Section, ColumnWidth, Columns)

        if #Own == 0 then
            continue
        end

        table.insert(Headings, {
            Title = Section.Name,
            X = Edge + 2,
            Y = Y,
            Width = Width,
            Height = HeadingHeight,
        })
        Y += HeadingHeight

        local Height: number = PackCards(Own, Columns, ColumnWidth, RowHeight)

        for _, v: Card in Own do
            v.Y += Y
            table.insert(Cards, {
                Group = v.Group,
                X = v.X,
                Y = v.Y,
                Width = v.Width,
                Height = v.Height,
            })
            AddRows(Rows, v, RowHeight)
        end

        Y += Height
    end

    Refill(Parts.Headings, Headings)
    Refill(Parts.Cards, Cards)
    Refill(Parts.Rows, Rows)
    Parts.Object.CanvasSize = UDim2.fromOffset(0, Y + 6)
end

local function PaintPool<Parts>(
    View: View,
    Parent: ScrollingFrame,
    Pool: WindowTypes.Pool<Parts>,
    Create: (View, ScrollingFrame) -> WindowTypes.Widget<Parts>,
    Draw: (View, WindowTypes.Widget<Parts>, Place) -> (),
    IsStale: (Place) -> boolean
): ()
    local Top: number = Parent.CanvasPosition.Y - Spare
    local Bottom: number = Top + View.PanelHeight + Spare * 2

    for Item: Place in Pool.Used do
        if Item.Y >= Bottom or Item.Y + Item.Height <= Top then
            Release(Pool, Item)
        end
    end

    for _, Item: Place in Pool.Items do
        if Item.Y >= Bottom or Item.Y + Item.Height <= Top then
            continue
        end

        local Widget: WindowTypes.Widget<Parts>? = Pool.Used[Item]

        if not Widget then
            local New: WindowTypes.Widget<Parts> = table.remove(Pool.Free) or Create(View, Parent)

            Pool.Used[Item], New.Item = New, Item
            New.Object.Visible = true
            Draw(View, New, Item)
        elseif IsStale(Item) then
            Draw(View, Widget, Item)
        end
    end
end

function Overview.Paint(View: View, Records: { [Types.Record]: boolean }, Groups: { [Group]: boolean }): ()
    local Parts = View.Parts.Overview

    if not Parts or View.Mode ~= "Overview" or not View:Shows("Panel") then
        return
    end

    local function IsStale(Item: Place): boolean
        return Item.Record ~= nil and Records[Item.Record] == true or Item.Group ~= nil and Groups[Item.Group] == true
    end

    PaintPool(View, Parts.Object, Parts.Headings, NewHeading, DrawHeading, IsStale)
    PaintPool(View, Parts.Object, Parts.Cards, NewCard, DrawCard, IsStale)
    PaintPool(View, Parts.Object, Parts.Rows, NewRow, DrawRow, IsStale)
end

return Overview
