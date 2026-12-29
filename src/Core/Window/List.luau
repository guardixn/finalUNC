local Theme: {[string]: any} = Import("Core/Window/Theme")
local Widgets: {[string]: any} = Import("Core/Window/Widgets")
local Catalog: {[string]: any} = Import("Core/Window/Catalog")

local List: {[string]: any} = {}

local Colors: {[string]: Color3} = Theme.Colors
local Small: number = Theme.Small

local Tabs: {{any}} = {
    {"All", {}},
    {"Failed", {"Broken", "Partial"}},
    {"Missing", {"Missing"}},
    {"Skipped", {"Skipped"}},
    {"Working", {"Working"}}
}

local function BuildSearch(View: any): ()
    local Parts: any = View.Parts
    local Search: any = Widgets.Text(Parts.Root, "Body", Small, {
        BackgroundColor3 = Colors.Raise,
        PlaceholderText = "Search functions",
        PlaceholderColor3 = Colors.Muted,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
        SelectionImageObject = View.Halo
    }, "TextBox")
    local Ring: any = Widgets.Outline(Search, Colors.Accent, 1.5)

    Parts.Search, Ring.Enabled = Search, false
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

local function BuildTabs(View: any): ()
    local Parts: any = View.Parts

    Parts.Tabs = Widgets.Box(Parts.Root, {})

    for Order: number, v: {any} in Tabs do
        local Tab: any = Widgets.Button(View, Parts.Tabs, {
            Name = `Tab {v[1]}`,
            BackgroundColor3 = Colors.Base,
            Position = UDim2.new((Order - 1) / #Tabs, 1, 0, 0),
            Size = UDim2.new(1 / #Tabs, -2, 1, 0)
        }, function(): ()
            View:SetFilter(v[1])
        end)

        Widgets.Round(Tab, 6)
        Parts[`Tab{v[1]}`] = Tab
        Parts[`TabCount{v[1]}`] = Widgets.Text(Tab, "Strong", Theme.Body, {
            TextXAlignment = Enum.TextXAlignment.Center,
            Position = UDim2.new(0, 0, 0.5, -19),
            Size = UDim2.new(1, 0, 0, 20)
        })
        Parts[`TabName{v[1]}`] = Widgets.Text(Tab, "Body", Small, {
            Text = v[1],
            TextXAlignment = Enum.TextXAlignment.Center,
            Position = UDim2.new(0, 0, 0.5, 0),
            Size = UDim2.new(1, 0, 0, 18)
        })
    end
end

local function BuildRows(View: any): ()
    local Parts: any = View.Parts

    Parts.List = Widgets.Scroll(Parts.Root)
    Parts.Empty = Widgets.Box(Parts.Root, {
        Visible = false
    })
    Widgets.Stack(Parts.Empty, "Vertical", 12)
    Widgets.Pad(Parts.Empty, 8, 8, 8, 0)
    Parts.EmptyText = Widgets.Paragraph(Parts.Empty, "Body", Small, 1, Colors.Muted)
    Widgets.Action(View, Parts.Empty, 2, "Show all functions", false, function(): ()
        View:ClearFilter()
    end)
    View.Rows = {}
    View:Listen(Parts.List:GetPropertyChangedSignal("CanvasPosition"), function(): ()
        View:Guard("function list", List.PaintRows, false, {}, {})
    end)
end

function List.Build(View: any): ()
    View:Guard("search", BuildSearch)
    View:Guard("tabs", BuildTabs)
    View:Guard("function list", BuildRows)
end

local function NewRow(View: any): ()
    local Row: any = {}

    Row.Object = Widgets.Button(View, View.Parts.List, {
        BackgroundColor3 = Colors.Base
    }, function(): ()
        if not Row.Item or Row.Item.Title then
            return
        end

        if Row.Item.Group then
            View:Fold(Row.Item.Group, Row.Item.IsOpen)
        else
            View:Select(Row.Item)
        end
    end)
    Widgets.Round(Row.Object, 6)
    Row.Icon = Widgets.NewIcon(Row.Object)
    Row.Sign = Widgets.NewSign(Row.Object)
    Row.Name = Widgets.Text(Row.Object, "Body", Small, {
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    Row.Count = Widgets.Text(Row.Object, "Body", Small, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -12, 0, 0),
        Size = UDim2.new(0, 60, 1, 0),
        TextColor3 = Colors.Muted,
        TextXAlignment = Enum.TextXAlignment.Right
    })
    View:Listen(Row.Object.MouseEnter, function(): ()
        Row.IsHovered = true
        List.Shade(View, Row)
    end)
    View:Listen(Row.Object.MouseLeave, function(): ()
        Row.IsHovered = false
        List.Shade(View, Row)
    end)
    table.insert(View.Rows, Row)
end

function List.Arrange(View: any): ()
    local Parts: any, IsShown: boolean = View.Parts, View:Shows("List")
    local Side: number = View.IsCompact and View.Width or math.clamp(math.floor(View.Width * 0.265), 344, 420)
    local Top: number = View.Top

    View.Side, View.RowHeight = Side, View.IsTouch and 40 or 32
    Parts.Search.Visible, Parts.Tabs.Visible = IsShown, IsShown

    if View.IsCompact and not View.IsNarrow then
        local Half: number = math.floor(Side * 0.36)

        Widgets.Place(Parts.Search, 12, Top, Half, 38)
        Widgets.Place(Parts.Tabs, 20 + Half, Top - 2, Side - Half - 32, 42)
        Top += 46
    else
        Widgets.Place(Parts.Search, 12, Top, Side - 24, View.IsTouch and 38 or 34)
        Widgets.Place(Parts.Tabs, 12, Top + (View.IsTouch and 44 or 40), Side - 24, 44)
        Top += View.IsTouch and 94 or 90
    end

    View.ListWidth, View.ListHeight = Side - 24, View.Height - Top - 8
    Widgets.Place(Parts.List, 12, Top, Side - 14, View.ListHeight)
    Widgets.Place(Parts.Empty, 12, Top, Side - 24, View.ListHeight)

    if not IsShown then
        Parts.List.Visible, Parts.Empty.Visible = false, false
    end

    for _ = #View.Rows + 1, math.ceil(View.ListHeight / View.RowHeight) + 1 do
        NewRow(View)
    end
end

local function CollectGroup(View: any, Items: {any}, Group: any, Title: string?): boolean
    local IsOpen: boolean, HasAny: boolean = not View:Folds()[Group], false

    for _, v: any in Group.Sorted do
        if not View:Matches(v) then
            continue
        end

        if not HasAny then
            if Title then
                table.insert(Items, {
                    Title = Title
                })
            end

            table.insert(Items, {
                Group = Group,
                IsOpen = IsOpen
            })
        end

        HasAny = true

        if IsOpen then
            table.insert(Items, v)
        end
    end

    return HasAny
end

function List.Collect(View: any): ()
    local Parts: any, Items: {any} = View.Parts, {}

    for _, Section: any in View.Catalog.Sections do
        local Title: string? = Section.Name

        for _, v: any in Section.Groups do
            if CollectGroup(View, Items, v, Title) then
                Title = nil
            end
        end
    end

    View.Items = Items
    Parts.List.CanvasSize = UDim2.fromOffset(0, #Items * View.RowHeight)
    Parts.List.Visible = #Items > 0 and View:Shows("List")
    Parts.Empty.Visible = #Items == 0 and View:Shows("List")
    Parts.EmptyText.Text = `There are no {string.lower(View.Filter)} functions.`

    if View.Query ~= "" then
        local Where: string = View.Filter == "All" and "" or ` in {View.Filter}`

        Parts.EmptyText.Text = `No function matches "{Widgets.Line(Parts.Search.Text)}"{Where}.`
    end
end

function List.Shade(View: any, Row: any): ()
    local IsSelected: boolean = Row.Item ~= nil and Row.Item == View.Selected
    local IsHovered: boolean = Row.IsHovered and Row.Item ~= nil and not Row.Item.Title

    Row.Object.BackgroundColor3 = IsSelected and Colors.AccentBack or IsHovered and Colors.Raise or Colors.Base
end

local function FillRow(View: any, Row: any, Left: number, Name: string, Count: string, Color: Color3): ()
    local Right: number = Count == "" and 4 or Widgets.Measure(Count) + 20

    Row.Name.Text, Row.Count.Text = Name, Count
    Row.Name.TextColor3 = Color
    Widgets.Place(Row.Name, Left, 0, View.ListWidth - Left - Right, View.RowHeight - 2)
end

local function PaintFunction(View: any, Row: any, Record: any): ()
    local State: string, Tally: any = View.Catalog.Known[Record], View.Catalog.Tallies[Record]
    local IsFailure: boolean = Catalog.IsFailure(Record)
    local HasCount: boolean = State == "Running" or IsFailure and Tally[1] < Tally[2]
    local Color: Color3 = (IsFailure or Record == View.Selected) and Colors.Text or Colors.Muted

    FillRow(View, Row, 42, Widgets.Line(Record.Name), HasCount and `{Tally[1]}/{Tally[2]}` or "", Color)
    Widgets.DrawIcon(Row.Icon, State, 19, math.floor(View.RowHeight / 2) - 8)
end

local function PaintRow(View: any, Row: any, Item: any): ()
    local Group: any = Item.Group
    local IsFunction: boolean = not Group and not Item.Title

    Row.Icon.Object.Visible = IsFunction
    Row.Sign[1].Visible, Row.Sign[2].Visible = Group ~= nil, Group ~= nil
    Row.Name.FontFace = Theme.Fonts[IsFunction and "Body" or "Medium"]
    List.Shade(View, Row)

    if IsFunction then
        PaintFunction(View, Row, Item)
    elseif Group then
        FillRow(View, Row, 30, Widgets.Line(Group.Name), `{Group.Counts.Working or 0}/{#Group.Sorted}`, Colors.Text)
        Widgets.DrawSign(Row.Sign, Item.IsOpen, 10, math.floor(View.RowHeight / 2) - 6)
    else
        FillRow(View, Row, 8, Item.Title, "", Colors.Muted)
    end
end

function List.PaintRows(View: any, IsForced: boolean, Records: any, Groups: any): ()
    local Rows: {any} = View.Rows
    local First: number = math.max(math.floor(View.Parts.List.CanvasPosition.Y / View.RowHeight), 0)

    for Offset: number = 1, #Rows do
        local Index: number = First + Offset
        local Row: any, Item: any = Rows[(Index - 1) % #Rows + 1], View.Items[Index]

        local IsStale: boolean = IsForced or Item ~= nil and (Records[Item] or Groups[Item.Group or Item]) == true

        if not IsStale and Row.Item == Item and Row.Index == Index then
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

function List.PaintTabs(View: any): ()
    local Parts: any, Counts: any = View.Parts, View.Catalog.Counts

    for _, v: {any} in Tabs do
        local Count: number = v[1] == "All" and #View.Settings.Records or 0
        local IsOn: boolean = View.Filter == v[1]

        for _, Status: string in v[2] do
            Count += Counts[Status] or 0
            IsOn = IsOn or View.Filter == Status
        end

        Parts[`TabCount{v[1]}`].Text = tostring(Count)
        Parts[`TabCount{v[1]}`].TextColor3 = (IsOn or Count > 0) and Colors.Text or Colors.Muted
        Parts[`TabName{v[1]}`].TextColor3 = IsOn and Colors.Text or Colors.Muted
        Parts[`Tab{v[1]}`].BackgroundColor3 = IsOn and Colors.Raise or Colors.Base
    end
end

function List.Reveal(View: any): ()
    local Object: any, Index: number? = View.Parts.List, table.find(View.Items, View.Selected)

    if not Index then
        return
    end

    local Top: number, Bottom: number = (Index - 1) * View.RowHeight, Index * View.RowHeight
    local Scroll: number = Object.CanvasPosition.Y

    if Top < Scroll + View.RowHeight or Bottom > Scroll + View.ListHeight - View.RowHeight then
        local Limit: number = math.max(#View.Items * View.RowHeight - View.ListHeight, 0)

        Object.CanvasPosition = Vector2.new(0, math.clamp(math.floor(Top - View.ListHeight / 3), 0, Limit))
    end
end

return List