local Theme: {[string]: any} = Import("Core/Window/Theme")
local Widgets: {[string]: any} = Import("Core/Window/Widgets")
local Catalog: {[string]: any} = Import("Core/Window/Catalog")

type Card = {
    Group: any,
    Records: {any},
    NameSpan: number,
    Span: number,
    Lanes: number,
    X: number,
    Y: number,
    Width: number,
    Height: number
}

local Overview: {[string]: any} = {}

local Colors: {[string]: Color3} = Theme.Colors
local Small: number = Theme.Small
local Edge: number, Gap: number, Inset: number = 12, 8, 8
local HeadingHeight: number, CardHead: number, CardFoot: number = 36, 46, 8
local ColumnLeast: number, RowExtra: number = 205, 22
local BarHeight: number = 5
local Spare: number = 60

local function NewPool(Create: (any) -> any, Draw: (any, any, any) -> ()): any
    return {
        Create = Create,
        Draw = Draw,
        Items = {},
        Used = {},
        Free = {}
    }
end

local function NewHeading(View: any): any
    return {
        Object = Widgets.Text(View.Parts.Overview, "Medium", Small, {
            TextColor3 = Colors.Muted,
            TextYAlignment = Enum.TextYAlignment.Bottom
        })
    }
end

local function DrawHeading(_: any, Widget: any, Item: any): ()
    Widget.Object.Text = Item.Title
    Widgets.Place(Widget.Object, Item.X, Item.Y, Item.Width, Item.Height - 8)
end

local function NewCard(View: any): any
    local Object: any = Widgets.Box(View.Parts.Overview, {
        BackgroundColor3 = Colors.Card
    })

    Widgets.Round(Object, 6)

    return {
        Object = Object,
        Name = Widgets.Text(Object, "Strong", Small, {
            Position = UDim2.fromOffset(Inset + 2, 8),
            Size = UDim2.new(1, -80, 0, 20)
        }),
        Count = Widgets.Text(Object, "Body", Small, {
            TextColor3 = Colors.Muted,
            TextXAlignment = Enum.TextXAlignment.Right,
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -Inset - 2, 0, 8),
            Size = UDim2.fromOffset(64, 20)
        }),
        Bar = Widgets.NewBar(Object, {
            Position = UDim2.fromOffset(Inset + 2, 33),
            Size = UDim2.new(1, -Inset * 2 - 4, 0, BarHeight)
        })
    }
end

local function DrawCard(View: any, Widget: any, Item: any): ()
    local Group: any = Item.Group
    local Counts: any, Total: number = Group.Counts, #Group.Sorted
    local Finished: number = Total - (Counts.Waiting or 0) - (Counts.Running or 0)
    local Parts: {{any}} = Finished == Total and Widgets.StatusParts(Counts) or {{Colors.Accent, Finished}}

    Widget.Name.Text = Widgets.Line(Group.Name)
    Widget.Count.Text = `{Counts.Working or 0}/{Total}`
    Widgets.Place(Widget.Object, Item.X, Item.Y, Item.Width, Item.Height)
    Widgets.FillBar(Widget.Bar, Item.Width - Inset * 2 - 4, BarHeight, Total, Parts)
end

local function NewRow(View: any): any
    local Row: any = {}

    Row.Object = Widgets.Button(View, View.Parts.Overview, {
        BackgroundColor3 = Colors.Border,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 2
    }, function(): ()
        View:Select(Row.Item.Record)
    end)
    Row.Object.FontFace = Theme.Fonts.Body
    Widgets.Round(Row.Object, 4)
    Widgets.Pad(Row.Object, 22, 0, 0, 0)
    Row.Icon = Widgets.NewIcon(Row.Object)

    for Event: string, Transparency: number in {
        MouseEnter = 0,
        MouseLeave = 1
    } do
        View:Listen(Row.Object[Event], function(): ()
            Row.Object.BackgroundTransparency = Transparency
        end)
    end

    return Row
end

local function DrawRow(View: any, Widget: any, Item: any): ()
    local Record: any = Item.Record
    local State: string = View.Catalog.Known[Record]
    local IsLoud: boolean = State == "Running" or Catalog.IsFailure(Record)

    Widget.Object.Text = Widgets.Line(Record.Name)
    Widget.Object.TextColor3 = IsLoud and Colors.Text or Colors.Muted
    Widget.Object.BackgroundTransparency = 1
    Widgets.Place(Widget.Object, Item.X, Item.Y, Item.Width, Item.Height)
    Widgets.DrawIcon(Widget.Icon, State, -20, math.floor(Item.Height / 2) - 7)
end

function Overview.Build(View: any): ()
    View.Parts.Overview = Widgets.Scroll(View.Parts.Panel)
    View.Pools = {
        NewPool(NewHeading, DrawHeading),
        NewPool(NewCard, DrawCard),
        NewPool(NewRow, DrawRow)
    }
    View:Listen(View.Parts.Overview:GetPropertyChangedSignal("CanvasPosition"), function(): ()
        View:Guard("overview", Overview.Paint, {}, {})
    end)
end

local function CollectCards(View: any, Section: any, ColumnWidth: number, Columns: number): {Card}
    local Cards: {Card} = {}

    for _, Group: any in Section.Groups do
        local Records: {any}, Longest: number = {}, 0

        for _, v: any in Group.Sorted do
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
                Height = 0
            })
        end
    end

    return Cards
end

local function StackCards(Cards: {Card}, Columns: number, ColumnWidth: number, RowHeight: number): number
    local Bottoms: {number} = table.create(Columns, 0)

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

local function PackCards(Cards: {Card}, Columns: number, ColumnWidth: number, RowHeight: number): number
    local BySize: {Card} = {table.unpack(Cards)}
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

local function AddRows(Rows: {any}, Card: Card, RowHeight: number): ()
    local Width: number = math.floor((Card.Width - Inset - (Card.Lanes - 1) * Gap) / Card.Lanes)
    local Count: number = math.ceil(#Card.Records / Card.Lanes)

    for Index: number, v: any in Card.Records do
        table.insert(Rows, {
            Record = v,
            X = Card.X + Inset + math.floor((Index - 1) / Count) * (Width + Gap),
            Y = Card.Y + CardHead + (Index - 1) % Count * RowHeight,
            Width = Width,
            Height = RowHeight
        })
    end
end

local function Release(Pool: any, Item: any): ()
    local Widget: any = Pool.Used[Item]

    Widget.Object.Visible = false
    Pool.Used[Item] = nil
    table.insert(Pool.Free, Widget)
end

function Overview.Layout(View: any): ()
    local Width: number = View.PanelWidth - Edge * 2 - 4
    local Columns: number = math.max(math.floor((Width + Gap) / (ColumnLeast + Gap)), 1)
    local ColumnWidth: number = math.floor((Width - (Columns - 1) * Gap) / Columns)
    local RowHeight: number, Y: number = View.IsTouch and 32 or 23, 0
    local Headings: {any}, All: {any}, Rows: {any} = {}, {}, {}

    for _, Section: any in View.Catalog.Sections do
        local Cards: {Card} = CollectCards(View, Section, ColumnWidth, Columns)

        if #Cards == 0 then
            continue
        end

        table.insert(Headings, {
            Title = Section.Name,
            X = Edge + 2,
            Y = Y,
            Width = Width,
            Height = HeadingHeight
        })
        Y += HeadingHeight

        local Height: number = PackCards(Cards, Columns, ColumnWidth, RowHeight)

        for _, v: Card in Cards do
            v.Y += Y
            table.insert(All, v)
            AddRows(Rows, v, RowHeight)
        end

        Y += Height
    end

    for Index: number, Items: {any} in {Headings, All, Rows} do
        local Pool: any = View.Pools[Index]

        for Item: any in Pool.Used do
            Release(Pool, Item)
        end

        Pool.Items = Items
    end

    View.Parts.Overview.CanvasSize = UDim2.fromOffset(0, Y + 6)
end

function Overview.Paint(View: any, Records: any, Groups: any): ()
    if View.Mode ~= "Overview" or not View:Shows("Panel") then
        return
    end

    local Top: number = View.Parts.Overview.CanvasPosition.Y - Spare
    local Bottom: number = Top + View.PanelHeight + Spare * 2

    for _, Pool: any in View.Pools do
        for Item: any in Pool.Used do
            if Item.Y >= Bottom or Item.Y + Item.Height <= Top then
                Release(Pool, Item)
            end
        end

        for _, Item: any in Pool.Items do
            if Item.Y >= Bottom or Item.Y + Item.Height <= Top then
                continue
            end

            local Widget: any = Pool.Used[Item]
            local IsStale: boolean = Item.Record and Records[Item.Record] or Item.Group and Groups[Item.Group]

            if not Widget then
                Widget = table.remove(Pool.Free) or Pool.Create(View)
                Pool.Used[Item], Widget.Item = Widget, Item
                Widget.Object.Visible = true
                IsStale = true
            end

            if IsStale then
                Pool.Draw(View, Widget, Item)
            end
        end
    end
end

return Overview