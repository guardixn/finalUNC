local Catalog = require("@finalUNC/Core/Window/Catalog")
local Theme = require("@finalUNC/Core/Window/Theme")
local Types = require("@finalUNC/Types")
local Widgets = require("@finalUNC/Core/Window/Widgets")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type Group = WindowTypes.Group
type ListItem = WindowTypes.ListItem
type Row = WindowTypes.Row
type View = WindowTypes.View

type Tab = {
    Filter: WindowTypes.Filter,
    Statuses: { Types.Status },
}

local List = {}

local Colors = Theme.Colors
local Small: number = Theme.Small
local Normal: WindowTypes.Weight, Heading: WindowTypes.Weight = "Body", "Medium"

local Tabs: { Tab } = {
    { Filter = "All", Statuses = {} },
    { Filter = "Failed", Statuses = { "Broken", "Partial" } },
    { Filter = "Missing", Statuses = { "Missing" } },
    { Filter = "Skipped", Statuses = { "Skipped" } },
    { Filter = "Working", Statuses = { "Working" } },
}

local function BuildSearch(View: View): ()
    local Search: TextBox = Widgets.Write(Instance.new("TextBox"), View.Root, "Body", Small, {
        BackgroundColor3 = Colors.Raise,
        PlaceholderText = "Search functions",
        PlaceholderColor3 = Colors.Muted,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
        SelectionImageObject = View.Halo,
    })
    local Ring: UIStroke = Widgets.Outline(Search, Colors.Accent, 1.5)

    View.Parts.Search, Ring.Enabled = Search, false
    Widgets.Round(Search, 6)
    Widgets.Pad(Search, 12, 12, 0, 0)
    View:Listen(Search.Focused, function(): ()
        Ring.Enabled = true
    end)
    View:Listen(Search.FocusLost, function(): ()
        Ring.Enabled = false
    end)
    View:Listen(Search:GetPropertyChangedSignal("Text"), function(): ()
        View:SetQuery(Search.Text)
    end)
end

local function BuildTabs(View: View): ()
    local Holder: Frame = Widgets.Box(View.Root, {})
    local Built = {
        Object = Holder,
        Items = {},
    }

    for Order: number, v: Tab in Tabs do
        local Object: TextButton = Widgets.Button(View, Holder, {
            Name = `Tab {v.Filter}`,
            BackgroundColor3 = Colors.Base,
            Position = UDim2.new((Order - 1) / #Tabs, 1, 0, 0),
            Size = UDim2.new(1 / #Tabs, -2, 1, 0),
        }, function(): ()
            View:SetFilter(v.Filter)
        end)

        Widgets.Round(Object, 6)
        Built.Items[v.Filter] = {
            Object = Object,
            Count = Widgets.Text(Object, "Strong", Theme.Body, {
                TextXAlignment = Enum.TextXAlignment.Center,
                Position = UDim2.new(0, 0, 0.5, -19),
                Size = UDim2.new(1, 0, 0, 20),
            }),
            Name = Widgets.Text(Object, "Body", Small, {
                Text = v.Filter,
                TextXAlignment = Enum.TextXAlignment.Center,
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.new(1, 0, 0, 18),
            }),
        }
    end

    View.Parts.Tabs = Built
end

local function BuildRows(View: View): ()
    local Object: ScrollingFrame = Widgets.Scroll(View.Root)
    local Empty: Frame = Widgets.Box(View.Root, {
        Visible = false,
    })

    Widgets.StackDown(Empty, 12)
    Widgets.Pad(Empty, 8, 8, 8, 0)
    View.Parts.List = {
        Object = Object,
        Empty = Empty,
        EmptyText = Widgets.Paragraph(Empty, "Body", Small, 1, Colors.Muted),
        Rows = {},
    }
    Widgets.Action(View, Empty, 2, "Show all functions", false, function(): ()
        View:ClearFilter()
    end)
    View:Listen(Object:GetPropertyChangedSignal("CanvasPosition"), function(): ()
        View:Guard("function list", function(): ()
            List.PaintRows(View, false, {}, {})
        end)
    end)
end

function List.Build(View: View): ()
    View:Guard("search", BuildSearch)
    View:Guard("tabs", BuildTabs)
    View:Guard("function list", BuildRows)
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

local function NewRow(View: View, Parent: ScrollingFrame): Row
    local Row: Row? = nil
    local Object: TextButton = Widgets.Button(View, Parent, {
        BackgroundColor3 = Colors.Base,
    }, function(): ()
        Press(View, Row and Row.Item)
    end)

    Widgets.Round(Object, 6)

    local New: Row = {
        Object = Object,
        Icon = Widgets.NewIcon(Object),
        Sign = Widgets.NewSign(Object),
        Name = Widgets.Text(Object, "Body", Small, {
            TextTruncate = Enum.TextTruncate.AtEnd,
        }),
        Count = Widgets.Text(Object, "Body", Small, {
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
        List.Shade(View, New)
    end)
    View:Listen(Object.MouseLeave, function(): ()
        New.IsHovered = false
        List.Shade(View, New)
    end)

    return New
end

function List.Arrange(View: View): ()
    local Parts: WindowTypes.Parts, IsShown: boolean = View.Parts, View:Shows("List")
    local Side: number = View.IsCompact and View.Width or math.clamp(math.floor(View.Width * 0.265), 344, 420)
    local IsShort: boolean, Half: number = View.IsCompact and not View.IsNarrow, math.floor(Side * 0.36)
    local Top: number = View.Top + (IsShort and 46 or View.IsTouch and 94 or 90)

    View.Side, View.RowHeight = Side, View.IsTouch and 40 or 32
    View.ListWidth, View.ListHeight = Side - 24, View.Height - Top - 8

    if Parts.Search then
        Parts.Search.Visible = IsShown
        Widgets.Place(Parts.Search, 12, View.Top, IsShort and Half or Side - 24, (IsShort or View.IsTouch) and 38 or 34)
    end

    if Parts.Tabs then
        Parts.Tabs.Object.Visible = IsShown

        if IsShort then
            Widgets.Place(Parts.Tabs.Object, 20 + Half, View.Top - 2, Side - Half - 32, 42)
        else
            Widgets.Place(Parts.Tabs.Object, 12, View.Top + (View.IsTouch and 44 or 40), Side - 24, 44)
        end
    end

    if not Parts.List then
        return
    end

    Widgets.Place(Parts.List.Object, 12, Top, Side - 14, View.ListHeight)
    Widgets.Place(Parts.List.Empty, 12, Top, Side - 24, View.ListHeight)

    if not IsShown then
        Parts.List.Object.Visible, Parts.List.Empty.Visible = false, false
    end

    for _ = #Parts.List.Rows + 1, math.ceil(View.ListHeight / View.RowHeight) + 1 do
        table.insert(Parts.List.Rows, NewRow(View, Parts.List.Object))
    end
end

local function CollectGroup(View: View, Items: { ListItem }, Group: Group, Title: string?): boolean
    local IsOpen: boolean, HasAny: boolean = not View:Folds()[Group], false

    for _, v: Types.Record in Group.Sorted do
        if not View:Matches(v) then
            continue
        end

        if not HasAny then
            if Title then
                table.insert(Items, {
                    Title = Title,
                    IsOpen = false,
                })
            end

            table.insert(Items, {
                Group = Group,
                IsOpen = IsOpen,
            })
        end

        HasAny = true

        if IsOpen then
            table.insert(Items, {
                Record = v,
                IsOpen = false,
            })
        end
    end

    return HasAny
end

function List.Collect(View: View): ()
    local Parts: WindowTypes.Parts, Items: { ListItem } = View.Parts, {}

    for _, Section: WindowTypes.Section in View.Catalog.Sections do
        local Title: string? = Section.Name

        for _, v: Group in Section.Groups do
            if CollectGroup(View, Items, v, Title) then
                Title = nil
            end
        end
    end

    View.Items = Items

    if not Parts.List then
        return
    end

    Parts.List.Object.CanvasSize = UDim2.fromOffset(0, #Items * View.RowHeight)
    Parts.List.Object.Visible = #Items > 0 and View:Shows("List")
    Parts.List.Empty.Visible = #Items == 0 and View:Shows("List")
    Parts.List.EmptyText.Text = `There are no {string.lower(View.Filter)} functions.`

    if View.Query ~= "" and Parts.Search then
        local Where: string = View.Filter == "All" and "" or ` in {View.Filter}`

        Parts.List.EmptyText.Text = `No function matches "{Widgets.Line(Parts.Search.Text)}"{Where}.`
    end
end

function List.Find(View: View, Record: Types.Record?): number?
    for Index: number, v: ListItem in View.Items do
        if Record and v.Record == Record then
            return Index
        end
    end

    return nil
end

function List.Shade(View: View, Row: Row): ()
    local Item: ListItem? = Row.Item
    local IsSelected: boolean = Item ~= nil and Item.Record ~= nil and Item.Record == View.Selected
    local IsHovered: boolean = Row.IsHovered and Item ~= nil and not Item.Title

    Row.Object.BackgroundColor3 = IsSelected and Colors.AccentBack or IsHovered and Colors.Raise or Colors.Base
end

local function FillRow(View: View, Row: Row, Left: number, Name: string, Count: string, Color: Color3): ()
    local Right: number = Count == "" and 4 or Widgets.Measure(Count) + 20

    Row.Name.Text, Row.Count.Text = Name, Count
    Row.Name.TextColor3 = Color
    Widgets.Place(Row.Name, Left, 0, View.ListWidth - Left - Right, View.RowHeight - 2)
end

local function PaintFunction(View: View, Row: Row, Record: Types.Record): ()
    local State: Types.Status, Tally: WindowTypes.Tally = View.Catalog.Known[Record], View.Catalog.Tallies[Record]
    local IsFailure: boolean = Catalog.IsFailure(Record)
    local HasCount: boolean = State == "Running" or IsFailure and Tally.Passed < Tally.Total
    local Color: Color3 = (IsFailure or Record == View.Selected) and Colors.Text or Colors.Muted

    FillRow(View, Row, 42, Widgets.Line(Record.Name), HasCount and `{Tally.Passed}/{Tally.Total}` or "", Color)
    Widgets.DrawIcon(Row.Icon, State, 19, math.floor(View.RowHeight / 2) - 8)
end

local function PaintRow(View: View, Row: Row, Item: ListItem): ()
    local Group: Group?, Record: Types.Record? = Item.Group, Item.Record

    Row.Icon.Object.Visible = Record ~= nil
    Row.Sign[1].Visible, Row.Sign[2].Visible = Group ~= nil, Group ~= nil
    Widgets.SetFont(Row.Name, Record and Normal or Heading)
    List.Shade(View, Row)

    if Record then
        PaintFunction(View, Row, Record)
    elseif Group then
        FillRow(View, Row, 30, Widgets.Line(Group.Name), `{Group.Counts.Working or 0}/{#Group.Sorted}`, Colors.Text)
        Widgets.DrawSign(Row.Sign, Item.IsOpen, 10, math.floor(View.RowHeight / 2) - 6)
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

function List.PaintRows(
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
            Widgets.Place(Row.Object, 0, (Index - 1) * View.RowHeight, View.ListWidth, View.RowHeight - 2)
            PaintRow(View, Row, Item)
        end
    end
end

function List.PaintTabs(View: View): ()
    local Counts: Types.Counts, Built = View.Catalog.Counts, View.Parts.Tabs

    if not Built then
        return
    end

    for _, v: Tab in Tabs do
        local Count: number = v.Filter == "All" and #View.Settings.Records or 0
        local IsOn: boolean, Item = View.Filter == v.Filter, Built.Items[v.Filter]

        for _, Status: Types.Status in v.Statuses do
            Count += Counts[Status] or 0
            IsOn = IsOn or View.Filter == Status
        end

        Item.Count.Text = tostring(Count)
        Item.Count.TextColor3 = (IsOn or Count > 0) and Colors.Text or Colors.Muted
        Item.Name.TextColor3 = IsOn and Colors.Text or Colors.Muted
        Item.Object.BackgroundColor3 = IsOn and Colors.Raise or Colors.Base
    end
end

function List.Reveal(View: View): ()
    local Built, Index: number? = View.Parts.List, List.Find(View, View.Selected)

    if not Built or not Index then
        return
    end

    local Top: number, Bottom: number = (Index - 1) * View.RowHeight, Index * View.RowHeight
    local Scroll: number = Built.Object.CanvasPosition.Y

    if Top < Scroll + View.RowHeight or Bottom > Scroll + View.ListHeight - View.RowHeight then
        local Limit: number = math.max(#View.Items * View.RowHeight - View.ListHeight, 0)

        Built.Object.CanvasPosition = Vector2.new(0, math.clamp(math.floor(Top - View.ListHeight / 3), 0, Limit))
    end
end

return List
