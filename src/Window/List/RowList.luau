local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Catalog = require("@finalUNC/Window/Catalog")
local Icons = require("@finalUNC/Window/Widgets/Icons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Strings = require("@finalUNC/Window/Widgets/Strings")
local Theme = require("@finalUNC/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type Group = WindowTypes.Group
type ListItem = WindowTypes.ListItem
type Row = WindowTypes.Row
type View = WindowTypes.View

local RowList = {}

local Colors = Theme.Colors
local Small: number = Theme.Small
local Normal: WindowTypes.Weight, Heading: WindowTypes.Weight = "Body", "Medium"

function RowList.Build(View: View): ()
    local Object: ScrollingFrame = Objects.Scroll(View.Root)
    local Empty: Frame = Objects.Box(View.Root, {
        Visible = false,
    })

    Layout.StackDown(Empty, 12)
    Layout.Pad(Empty, 8, 8, 8, 0)
    View.Parts.List = {
        Object = Object,
        Empty = Empty,
        EmptyText = Objects.Paragraph(Empty, "Body", Small, 1, Colors.Muted),
        Rows = {},
    }
    Buttons.Action(View, Empty, 2, "Show all functions", false, function(): ()
        View:ClearFilter()
    end)
    View:Listen(Object:GetPropertyChangedSignal("CanvasPosition"), function(): ()
        View:Guard("function list", function(): ()
            RowList.Paint(View, false, {}, {})
        end)
    end)
end

local function Press(View: View, Item: ListItem?): ()
    if not Item then
        return
    elseif Item.Group then
        View:Fold(Item.Group, Item.IsOpen)
    elseif Item.Record then
        View:Select(Item.Record)
    end
end

function RowList.NewRow(View: View, Parent: ScrollingFrame): Row
    local Row: Row? = nil
    local Object: TextButton = Buttons.New(View, Parent, {
        BackgroundColor3 = Colors.Base,
    }, function(): ()
        Press(View, Row and Row.Item)
    end)

    Layout.Round(Object, 6)

    local New: Row = {
        Object = Object,
        Icon = Icons.New(Object),
        Sign = Icons.NewSign(Object),
        Name = Objects.Text(Object, "Body", Small, {
            TextTruncate = Enum.TextTruncate.AtEnd,
        }),
        Count = Objects.Text(Object, "Body", Small, {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -12, 0, 0),
            Size = UDim2.new(0, 60, 1, 0),
            TextColor3 = Colors.Muted,
            TextXAlignment = Enum.TextXAlignment.Right,
        }),
        Index = 0,
        IsHovered = false,
    }

    Row = New
    View:Listen(Object.MouseEnter, function(): ()
        New.IsHovered = true
        RowList.Shade(View, New)
    end)
    View:Listen(Object.MouseLeave, function(): ()
        New.IsHovered = false
        RowList.Shade(View, New)
    end)

    return New
end

function RowList.Shade(View: View, Row: Row): ()
    local Item: ListItem? = Row.Item
    local IsSelected: boolean = Item ~= nil and Item.Record ~= nil and Item.Record == View.Selected
    local IsHovered: boolean = Row.IsHovered and Item ~= nil and not Item.Title

    Row.Object.BackgroundColor3 = IsSelected and Colors.AccentBack or IsHovered and Colors.Raise or Colors.Base
end

local function FillRow(View: View, Row: Row, Left: number, Name: string, Count: string, Color: Color3): ()
    local Right: number = Count == "" and 4 or Strings.Measure(Count) + 20

    Row.Name.Text, Row.Count.Text = Name, Count
    Row.Name.TextColor3 = Color
    Layout.Place(Row.Name, Left, 0, View.ListWidth - Left - Right, View.RowHeight - 2)
end

local function PaintFunction(View: View, Row: Row, Record: Types.Record): ()
    local State: Types.Status, Tally: WindowTypes.Tally = View.Catalog.Known[Record], View.Catalog.Tallies[Record]
    local IsFailure: boolean = Catalog.IsFailure(Record)
    local HasCount: boolean = State == "Running" or IsFailure and Tally.Passed < Tally.Total
    local Color: Color3 = (IsFailure or Record == View.Selected) and Colors.Text or Colors.Muted

    FillRow(View, Row, 42, Strings.Line(Record.Name), HasCount and `{Tally.Passed}/{Tally.Total}` or "", Color)
    Icons.Draw(Row.Icon, State, 19, math.floor(View.RowHeight / 2) - 8)
end

local function PaintRow(View: View, Row: Row, Item: ListItem): ()
    local Group: Group?, Record: Types.Record? = Item.Group, Item.Record

    Row.Icon.Object.Visible = Record ~= nil
    Row.Sign[1].Visible, Row.Sign[2].Visible = Group ~= nil, Group ~= nil
    Objects.SetFont(Row.Name, Record and Normal or Heading)
    RowList.Shade(View, Row)

    if Record then
        PaintFunction(View, Row, Record)
    elseif Group then
        FillRow(View, Row, 30, Strings.Line(Group.Name), `{Group.Counts.Working or 0}/{#Group.Sorted}`, Colors.Text)
        Icons.DrawSign(Row.Sign, Item.IsOpen, 10, math.floor(View.RowHeight / 2) - 6)
    else
        FillRow(View, Row, 8, Item.Title or "", "", Colors.Muted)
    end
end

local function IsStale(Item: ListItem?, Records: { [Types.Record]: boolean }, Groups: { [Group]: boolean }): boolean
    if not Item then
        return false
    elseif Item.Record then
        return Records[Item.Record] == true
    end

    return Item.Group ~= nil and Groups[Item.Group] == true
end

function RowList.Paint(
    View: View,
    IsForced: boolean,
    Records: { [Types.Record]: boolean },
    Groups: { [Group]: boolean }
): ()
    local Built = View.Parts.List

    if not Built then
        return
    end

    local Rows: { Row } = Built.Rows
    local First: number = math.max(math.floor(Built.Object.CanvasPosition.Y / View.RowHeight), 0)

    for Offset: number = 1, #Rows do
        local Index: number = First + Offset
        local Row: Row, Item: ListItem? = Rows[(Index - 1) % #Rows + 1], View.Items[Index]

        if not IsForced and not IsStale(Item, Records, Groups) and Row.Item == Item and Row.Index == Index then
            continue
        end

        Row.Item, Row.Index = Item, Index
        Row.Object.Visible = Item ~= nil

        if Item then
            Layout.Place(Row.Object, 0, (Index - 1) * View.RowHeight, View.ListWidth, View.RowHeight - 2)
            PaintRow(View, Row, Item)
        end
    end
end

return RowList
