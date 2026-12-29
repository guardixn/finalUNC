local Theme: {[string]: any} = Import("Core/Window/Theme")

local Widgets: {[string]: any} = {}

local Colors: {[string]: Color3} = Theme.Colors
local TextLimit: number = 4000

local WidthGroups: {{any}} = {
    {3.4, "!',.:;I`ijl"},
    {4, " |"},
    {4.5, "()-"},
    {5, "[]ft"},
    {5.4, "\"*/1\\_r"},
    {6, "^{}"},
    {6.4, "Jsxz"},
    {7, "+7<=>?Tkvy"},
    {7.5, "$EFLSZac"},
    {8.5, "0ABKR"},
    {9.3, "UV#&CDGHN"},
    {10, "OQw"},
    {12, "%@MWm"}
}

local Widths: {[string]: number} = {}

for _, v: {any} in WidthGroups do
    for Letter: string in string.gmatch(v[2], ".") do
        Widths[Letter] = v[1]
    end
end

function Widgets.Measure(Text: string): number
    local Total: number = 0

    for Letter: string in string.gmatch(Text, ".") do
        Total += Widths[Letter] or 7.9
    end

    return math.ceil(Total)
end

function Widgets.Plain(Value: any): string
    local Text: string = string.gsub(tostring(Value), "\t", "    ")

    if #Text > TextLimit then
        Text = `{string.sub(Text, 1, TextLimit)}... (cut here, copy it to read all {#Text} characters)`
    end

    local Unsafe: string = utf8.len(Text) and "[^\n\32-\126\128-\255]" or "[^\n\32-\126]"

    return (string.gsub(Text, Unsafe, function(Byte: string): string
        return string.format("\\x%02X", string.byte(Byte))
    end))
end

function Widgets.Line(Value: any): string
    return (string.gsub(Widgets.Plain(Value), "%s+", " "))
end

local function Assign(Object: any, Key: string, Value: any): ()
    Object[Key] = Value
end

function Widgets.Make(ClassName: string, Parent: any, Properties: {[string]: any}): any
    local Object: any = Instance.new(ClassName)

    for Key: string, Value: any in Properties do
        pcall(Assign, Object, Key, Value)
    end

    Object.Parent = Parent

    return Object
end

function Widgets.Box(Parent: any, Properties: {[string]: any}, ClassName: string?): any
    Properties.BorderSizePixel = 0
    Properties.BackgroundTransparency = Properties.BackgroundTransparency or Properties.BackgroundColor3 and 0 or 1

    return Widgets.Make(ClassName or "Frame", Parent, Properties)
end

function Widgets.Round(Object: any, Radius: number): any
    return Widgets.Make("UICorner", Object, {
        CornerRadius = UDim.new(0, Radius)
    })
end

function Widgets.Outline(Object: any, Color: Color3, Thickness: number): any
    return Widgets.Make("UIStroke", Object, {
        Color = Color,
        Thickness = Thickness,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    })
end

function Widgets.Pad(Object: any, Left: number, Right: number, Top: number, Bottom: number): any
    return Widgets.Make("UIPadding", Object, {
        PaddingLeft = UDim.new(0, Left),
        PaddingRight = UDim.new(0, Right),
        PaddingTop = UDim.new(0, Top),
        PaddingBottom = UDim.new(0, Bottom)
    })
end

function Widgets.Stack(Object: any, Direction: string, Gap: number, Side: string?): any
    return Widgets.Make("UIListLayout", Object, {
        FillDirection = Enum.FillDirection[Direction],
        HorizontalAlignment = Enum.HorizontalAlignment[Side or "Left"],
        VerticalAlignment = Enum.VerticalAlignment[Direction == "Horizontal" and "Center" or "Top"],
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, Gap)
    })
end

function Widgets.Place(Object: any, X: number, Y: number, Width: number, Height: number): ()
    Object.Position = UDim2.fromOffset(X, Y)
    Object.Size = UDim2.fromOffset(math.max(Width, 0), math.max(Height, 0))
end

function Widgets.Text(Parent: any, Weight: string, Size: number, Properties: {[string]: any}, ClassName: string?): any
    Properties.FontFace = Theme.Fonts[Weight]
    Properties.TextSize = Size
    Properties.TextColor3 = Properties.TextColor3 or Colors.Text
    Properties.TextXAlignment = Properties.TextXAlignment or Enum.TextXAlignment.Left
    Properties.Text = Properties.Text or ""
    Properties.RichText = false
    Properties.AutoLocalize = false

    return Widgets.Box(Parent, Properties, ClassName or "TextLabel")
end

function Widgets.Paragraph(Parent: any, Weight: string, Size: number, Order: number, Color: Color3): any
    return Widgets.Text(Parent, Weight, Size, {
        LayoutOrder = Order,
        TextColor3 = Color,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0)
    })
end

function Widgets.Scroll(Parent: any): any
    return Widgets.Box(Parent, {
        ScrollBarThickness = 6,
        ScrollBarImageColor3 = Colors.Scroll,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        CanvasSize = UDim2.new(),
        Selectable = false
    }, "ScrollingFrame")
end

function Widgets.Page(Parent: any): any
    local Scroll: any = Widgets.Scroll(Parent)

    Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    Widgets.Stack(Scroll, "Vertical", 8)
    Widgets.Pad(Scroll, 20, 20, 14, 20)

    return Scroll
end

function Widgets.Button(View: any, Parent: any, Properties: {[string]: any}, Action: () -> ()): any
    Properties.AutoButtonColor = false
    Properties.SelectionImageObject = View.Halo

    local Object: any = Widgets.Text(Parent, "Medium", Theme.Small, Properties, "TextButton")

    View:Listen(Object.Activated, Action)

    return Object
end

function Widgets.Hover(View: any, Object: any, Rest: Color3, Over: Color3): ()
    View:Listen(Object.MouseEnter, function(): ()
        View:Animate(Object, 0.1, {
            BackgroundColor3 = Over
        })
    end)
    View:Listen(Object.MouseLeave, function(): ()
        View:Animate(Object, 0.1, {
            BackgroundColor3 = Rest
        })
    end)
end

function Widgets.Action(View: any, Parent: any, Order: number, Text: string, IsPrimary: boolean, Action: () -> ()): any
    local Rest: Color3 = IsPrimary and Colors.Accent or Colors.Raise
    local Object: any = Widgets.Button(View, Parent, {
        Text = Text,
        LayoutOrder = Order,
        BackgroundColor3 = Rest,
        TextXAlignment = Enum.TextXAlignment.Center,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 30)
    }, Action)

    Widgets.Round(Object, 6)
    Widgets.Pad(Object, 12, 12, 0, 0)
    Widgets.Hover(View, Object, Rest, IsPrimary and Colors.AccentOver or Colors.Border)

    return Object
end

function Widgets.NewIcon(Parent: any): any
    local Icon: any = {}

    Icon.Object = Widgets.Text(Parent, "Strong", 13, {
        BackgroundColor3 = Colors.Green,
        TextColor3 = Colors.Base,
        TextXAlignment = Enum.TextXAlignment.Center
    })
    Widgets.Round(Icon.Object, 7)
    Icon.Ring = Widgets.Outline(Icon.Object, Colors.Green, 2)

    return Icon
end

function Widgets.DrawIcon(Icon: any, State: string, X: number, Y: number): ()
    local Look: any = Theme.Looks[State] or Theme.Looks.Waiting
    local IsSolid: boolean = Look.Fill == "Full"
    local Inset: number, Size: number = IsSolid and 0 or 2, IsSolid and 14 or 10

    Icon.Object.Text = Look.Letter
    Icon.Object.BackgroundColor3 = Look.Color
    Icon.Object.BackgroundTransparency = Look.Fill == "Ring" and 1 or 0
    Icon.Ring.Enabled = not IsSolid
    Icon.Ring.Color = Look.Color
    Widgets.Place(Icon.Object, X + Inset, Y + Inset, Size, Size)

    if Icon.Half then
        Icon.Half.Enabled = Look.Fill == "Half"
    elseif Look.Fill == "Half" then
        Icon.Half = Widgets.Make("UIGradient", Icon.Object, {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.5, 0),
                NumberSequenceKeypoint.new(0.501, 1),
                NumberSequenceKeypoint.new(1, 1)
            })
        })
    end
end

function Widgets.NewSign(Parent: any): any
    local Sign: any = {}

    for Stroke: number = 1, 2 do
        Sign[Stroke] = Widgets.Box(Parent, {
            BackgroundColor3 = Colors.Muted
        })
    end

    return Sign
end

function Widgets.DrawSign(Sign: any, IsOpen: boolean, X: number, Y: number): ()
    Widgets.Place(Sign[1], X, Y + 4, 10, 2)
    Widgets.Place(Sign[2], X + 4, Y, 2, 10)
    Sign[2].Visible = not IsOpen
end

function Widgets.NewBar(Parent: any, Properties: {[string]: any}): any
    Properties.BackgroundColor3 = Colors.Border

    local Bar: any = {
        Object = Widgets.Box(Parent, Properties),
        Pieces = {}
    }

    Widgets.Round(Bar.Object, 5)

    return Bar
end

function Widgets.FillBar(Bar: any, Width: number, Height: number, Total: number, Parts: {{any}}): ()
    local Gap: number, Least: number = 2, math.min(Height, 8)
    local Used: number, Sum: number, Left: number = 0, 0, 0

    for _, v: {any} in Parts do
        if v[2] > 0 then
            Used += 1
            Sum += v[2]
        end
    end

    local IsFull: boolean = Sum >= Total and Used > 0
    local Free: number = Width - (Used - 1) * Gap - Used * Least
    local Index: number = 0

    Bar.Object.BackgroundTransparency = IsFull and 1 or 0

    for _, v: {any} in Parts do
        if v[2] <= 0 then
            continue
        end

        Index += 1

        if not Bar.Pieces[Index] then
            Bar.Pieces[Index] = Widgets.Box(Bar.Object, {
                BackgroundColor3 = v[1]
            })
            Widgets.Round(Bar.Pieces[Index], 5)
        end

        local Piece: any = Bar.Pieces[Index]
        local Length: number = math.floor(Least + Free * v[2] / math.max(Total, 1))

        if IsFull and Index == Used then
            Length = Width - Left
        end

        Piece.BackgroundColor3 = v[1]
        Piece.Visible = true
        Widgets.Place(Piece, Left, 0, Length, Height)
        Left += Length + Gap
    end

    for Position: number = Used + 1, #Bar.Pieces do
        Bar.Pieces[Position].Visible = false
    end
end

function Widgets.StatusParts(Counts: {[string]: number}, IsLit: ((string) -> boolean)?): {{any}}
    local Parts: {{any}} = {}

    for _, v: string in Theme.Statuses do
        local Color: Color3 = Theme.Looks[v].Color

        if IsLit and not IsLit(v) then
            Color = Color:Lerp(Colors.Base, 0.7)
        end

        table.insert(Parts, {Color, Counts[v] or 0})
    end

    return Parts
end

return Widgets