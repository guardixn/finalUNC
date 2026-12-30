local Env = require("@finalUNC/Core/Env")
local Theme = require("@finalUNC/Core/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type Properties = WindowTypes.Properties
type View = WindowTypes.View
type Weight = WindowTypes.Weight

type WidthGroup = {
    Width: number,
    Letters: string,
}

local Widgets = {}

local Colors = Theme.Colors
local TextLimit: number = 4000
local IconSize: number = 18

local WidthGroups: { WidthGroup } = {
    { Width = 3.4, Letters = "!',.:;I`ijl" },
    { Width = 4, Letters = " |" },
    { Width = 4.5, Letters = "()-" },
    { Width = 5, Letters = "[]ft" },
    { Width = 5.4, Letters = '"*/1\\_r' },
    { Width = 6, Letters = "^{}" },
    { Width = 6.4, Letters = "Jsxz" },
    { Width = 7, Letters = "+7<=>?Tkvy" },
    { Width = 7.5, Letters = "$EFLSZac" },
    { Width = 8.5, Letters = "0ABKR" },
    { Width = 9.3, Letters = "UV#&CDGHN" },
    { Width = 10, Letters = "OQw" },
    { Width = 12, Letters = "%@MWm" },
}

local Widths: { [string]: number } = {}

for _, v: WidthGroup in WidthGroups do
    for Letter: string in string.gmatch(v.Letters, ".") do
        Widths[Letter] = v.Width
    end
end

function Widgets.Measure(Text: string): number
    local Total: number = 0

    for Letter: string in string.gmatch(Text, ".") do
        Total += Widths[Letter] or 7.9
    end

    return math.ceil(Total)
end

function Widgets.Plain(Value: unknown): string
    local Text: string = string.gsub(tostring(Value), "\t", "    ")

    if #Text > TextLimit then
        Text = `{string.sub(Text, 1, TextLimit)}... (cut here, copy it to read all {#Text} characters)`
    end

    local Unsafe: string = utf8.len(Text) and "[^\n\32-\126\128-\255]" or "[^\n\32-\126]"

    return (
        string.gsub(Text, Unsafe, function(Byte: string): string
            return string.format("\\x%02X", string.byte(Byte))
        end)
    )
end

function Widgets.Line(Value: unknown): string
    return (string.gsub(Widgets.Plain(Value), "%s+", " "))
end

local function Assign(Object: any, Key: string, Value: any): ()
    Object[Key] = Value
end

function Widgets.Make<T>(Object: T & Instance, Parent: Instance?, Properties: Properties): T
    for Key: string, Value: any in Properties do
        pcall(Assign, Object, Key, Value)
    end

    Object.Parent = Parent

    return Object
end

function Widgets.Fill<T>(Object: T & Instance, Parent: Instance?, Properties: Properties): T
    Properties.BorderSizePixel = 0
    Properties.BackgroundTransparency = Properties.BackgroundTransparency or Properties.BackgroundColor3 and 0 or 1

    return Widgets.Make(Object, Parent, Properties)
end

function Widgets.Write<T>(Object: T & Instance, Parent: Instance?, Weight: Weight, Size: number, Properties: Properties): T
    Properties.FontFace = Theme.Fonts[Weight]
    Properties.TextSize = Size
    Properties.TextColor3 = Properties.TextColor3 or Colors.Text
    Properties.TextXAlignment = Properties.TextXAlignment or Enum.TextXAlignment.Left
    Properties.Text = Properties.Text or ""
    Properties.RichText = false
    Properties.AutoLocalize = false

    return Widgets.Fill(Object, Parent, Properties)
end

function Widgets.Box(Parent: Instance?, Properties: Properties): Frame
    return Widgets.Fill(Instance.new("Frame"), Parent, Properties)
end

function Widgets.Text(Parent: Instance, Weight: Weight, Size: number, Properties: Properties): TextLabel
    return Widgets.Write(Instance.new("TextLabel"), Parent, Weight, Size, Properties)
end

function Widgets.SetFont(Object: TextLabel | TextButton, Weight: Weight): ()
    local Font: Font? = Theme.Fonts[Weight]

    if Font then
        Object.FontFace = Font
    end
end

function Widgets.Round(Object: Instance, Radius: number): ()
    Widgets.Make(Instance.new("UICorner"), Object, {
        CornerRadius = UDim.new(0, Radius),
    })
end

function Widgets.Outline(Object: Instance, Color: Color3, Thickness: number): UIStroke
    return Widgets.Make(Instance.new("UIStroke"), Object, {
        Color = Color,
        Thickness = Thickness,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

function Widgets.Pad(Object: Instance, Left: number, Right: number, Top: number, Bottom: number): UIPadding
    return Widgets.Make(Instance.new("UIPadding"), Object, {
        PaddingLeft = UDim.new(0, Left),
        PaddingRight = UDim.new(0, Right),
        PaddingTop = UDim.new(0, Top),
        PaddingBottom = UDim.new(0, Bottom),
    })
end

function Widgets.SetPad(Object: Instance, Left: number, Right: number): ()
    local Space: UIPadding? = Object:FindFirstChildOfClass("UIPadding")

    if Space then
        Space.PaddingLeft, Space.PaddingRight = UDim.new(0, Left), UDim.new(0, Right)
    end
end

function Widgets.StackDown(Object: Instance, Gap: number): ()
    Widgets.Make(Instance.new("UIListLayout"), Object, {
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, Gap),
    })
end

function Widgets.StackAcross(Object: Instance, Gap: number, Side: Enum.HorizontalAlignment?): UIListLayout
    return Widgets.Make(Instance.new("UIListLayout"), Object, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Side or Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, Gap),
    })
end

function Widgets.Place(Object: GuiObject, X: number, Y: number, Width: number, Height: number): ()
    Object.Position = UDim2.fromOffset(X, Y)
    Object.Size = UDim2.fromOffset(math.max(Width, 0), math.max(Height, 0))
end

function Widgets.Paragraph(Parent: Instance, Weight: Weight, Size: number, Order: number, Color: Color3): TextLabel
    return Widgets.Text(Parent, Weight, Size, {
        LayoutOrder = Order,
        TextColor3 = Color,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
    })
end

function Widgets.Scroll(Parent: Instance): ScrollingFrame
    return Widgets.Fill(Instance.new("ScrollingFrame"), Parent, {
        ScrollBarThickness = 6,
        ScrollBarImageColor3 = Colors.Scroll,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        CanvasSize = UDim2.new(),
        Selectable = false,
    })
end

function Widgets.Page(Parent: Instance): ScrollingFrame
    local Scroll: ScrollingFrame = Widgets.Scroll(Parent)

    Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    Widgets.StackDown(Scroll, 8)
    Widgets.Pad(Scroll, 20, 20, 14, 20)

    return Scroll
end

function Widgets.Button(View: View, Parent: Instance, Properties: Properties, Action: () -> ()): TextButton
    Properties.AutoButtonColor = false
    Properties.SelectionImageObject = View.Halo

    local Object: TextButton = Widgets.Write(Instance.new("TextButton"), Parent, "Medium", Theme.Small, Properties)

    View:Listen(Object.Activated, function(): ()
        Action()
    end)

    return Object
end

function Widgets.Hover(View: View, Object: GuiObject, Rest: Color3, Over: Color3): ()
    View:Listen(Object.MouseEnter, function(): ()
        View:Animate(Object, 0.1, {
            BackgroundColor3 = Over,
        })
    end)
    View:Listen(Object.MouseLeave, function(): ()
        View:Animate(Object, 0.1, {
            BackgroundColor3 = Rest,
        })
    end)
end

function Widgets.Action(
    View: View,
    Parent: Instance,
    Order: number,
    Text: string,
    IsPrimary: boolean,
    Action: () -> ()
): TextButton
    local Rest: Color3 = IsPrimary and Colors.Accent or Colors.Raise
    local Object: TextButton = Widgets.Button(View, Parent, {
        Text = Text,
        LayoutOrder = Order,
        BackgroundColor3 = Rest,
        TextXAlignment = Enum.TextXAlignment.Center,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 30),
    }, Action)

    Widgets.Round(Object, 6)
    Widgets.Pad(Object, 12, 12, 0, 0)
    Widgets.Hover(View, Object, Rest, IsPrimary and Colors.AccentOver or Colors.Border)

    return Object
end

local function MeasureIcon(): number
    local Params: GetTextBoundsParams = Instance.new("GetTextBoundsParams")

    Params.Text, Params.Size, Params.Width = "circle-x", IconSize, 1000
    Params.Font = Theme.Fonts.Icon :: Font

    return game:GetService("TextService"):GetTextBoundsAsync(Params).X
end

-- The icon font belongs to Roblox and its place can change. Without it an icon name is a long word, so the window draws dots
function Widgets.FindIcons(): ()
    local Success: boolean, Width: unknown = Env.Within(1, MeasureIcon)

    if not Success or type(Width) ~= "number" or Width <= 0 or Width > IconSize * 1.5 then
        Theme.Fonts.Icon, Theme.Fonts.IconLine = nil, nil
    end
end

function Widgets.HasIcons(): boolean
    return Theme.Fonts.Icon ~= nil
end

function Widgets.UseIcon(Object: TextButton, Icon: string, Size: number): ()
    if Widgets.HasIcons() then
        Object.Text, Object.TextSize = Icon, Size
        Widgets.SetFont(Object, "Icon")
    end
end

function Widgets.NewIcon(Parent: Instance): WindowTypes.Icon
    if Widgets.HasIcons() then
        return {
            Object = Widgets.Text(Parent, "Icon", IconSize, {
                TextXAlignment = Enum.TextXAlignment.Center,
            }),
        }
    end

    local Object: TextLabel = Widgets.Text(Parent, "Strong", IconSize, {
        BackgroundColor3 = Colors.Green,
    })

    Widgets.Round(Object, 7)

    return {
        Object = Object,
        Ring = Widgets.Outline(Object, Colors.Green, 2),
    }
end

local function DrawDot(Icon: WindowTypes.Icon, Ring: UIStroke, Look: WindowTypes.Look, X: number, Y: number): ()
    local IsSolid: boolean = Look.Fill == "Full"
    local Inset: number, Size: number = IsSolid and 0 or 2, IsSolid and 14 or 10

    Icon.Object.BackgroundColor3 = Look.Color
    Icon.Object.BackgroundTransparency = Look.Fill == "Ring" and 1 or 0
    Ring.Enabled = not IsSolid
    Ring.Color = Look.Color
    Widgets.Place(Icon.Object, X + Inset, Y + Inset, Size, Size)

    if Icon.Half then
        Icon.Half.Enabled = Look.Fill == "Half"
    elseif Look.Fill == "Half" then
        Icon.Half = Widgets.Make(Instance.new("UIGradient"), Icon.Object, {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.5, 0),
                NumberSequenceKeypoint.new(0.501, 1),
                NumberSequenceKeypoint.new(1, 1),
            }),
        })
    end
end

function Widgets.DrawIcon(Icon: WindowTypes.Icon, State: WindowTypes.LookName, X: number, Y: number): ()
    local Look: WindowTypes.Look = Theme.Looks[State] or Theme.Looks.Waiting
    local Weight: Weight = Look.Fill == "Ring" and "IconLine" or "Icon"

    if Icon.Ring then
        DrawDot(Icon, Icon.Ring, Look, X, Y)
        return
    end

    Icon.Object.Text = Look.Icon
    Icon.Object.TextColor3 = Look.Color
    Widgets.SetFont(Icon.Object, Weight)
    Widgets.Place(Icon.Object, X - 2, Y - 2, IconSize, IconSize)
end

function Widgets.NewSign(Parent: Instance): { Frame }
    local Sign: { Frame } = {}

    for Stroke: number = 1, 2 do
        Sign[Stroke] = Widgets.Box(Parent, {
            BackgroundColor3 = Colors.Muted,
        })
    end

    return Sign
end

function Widgets.DrawSign(Sign: { Frame }, IsOpen: boolean, X: number, Y: number, Move: WindowTypes.Move?): ()
    local Rotation: number = IsOpen and 90 or 0

    Widgets.Place(Sign[1], X, Y + 4, 10, 2)
    Widgets.Place(Sign[2], X + 4, Y, 2, 10)

    if Move then
        Move(Sign[2], {
            Rotation = Rotation,
        })
    else
        Sign[2].Rotation = Rotation
    end
end

function Widgets.NewBar(Parent: Instance, Properties: Properties): WindowTypes.Bar
    Properties.BackgroundColor3 = Colors.Border

    local Object: Frame = Widgets.Box(Parent, Properties)

    Widgets.Round(Object, 5)

    return {
        Object = Object,
        Pieces = {},
        Goals = {},
    }
end

local function PieceOf(Bar: WindowTypes.Bar, Index: number, Color: Color3): Frame
    if not Bar.Pieces[Index] then
        Bar.Pieces[Index] = Widgets.Box(Bar.Object, {
            BackgroundColor3 = Color,
        })
        Widgets.Round(Bar.Pieces[Index], 5)
    end

    return Bar.Pieces[Index]
end

local function MovePiece(
    Bar: WindowTypes.Bar,
    Index: number,
    Left: number,
    Length: number,
    Height: number,
    Move: WindowTypes.Move?
): ()
    local Goal: number = Left * 100000 + Length

    if not Move then
        Widgets.Place(Bar.Pieces[Index], Left, 0, Length, Height)
    elseif Bar.Goals[Index] ~= Goal then
        Move(Bar.Pieces[Index], {
            Position = UDim2.fromOffset(Left, 0),
            Size = UDim2.fromOffset(math.max(Length, 0), Height),
        })
    end

    Bar.Goals[Index] = Goal
end

function Widgets.FillBar(
    Bar: WindowTypes.Bar,
    Width: number,
    Height: number,
    Total: number,
    Shares: { WindowTypes.Share },
    Move: WindowTypes.Move?
): ()
    local Gap: number, Least: number = 2, math.min(Height, 8)
    local Used: number, Sum: number, Left: number = 0, 0, 0

    for _, v: WindowTypes.Share in Shares do
        if v.Count > 0 then
            Used += 1
            Sum += v.Count
        end
    end

    local IsFull: boolean = Sum >= Total and Used > 0
    local Free: number = Width - (Used - 1) * Gap - Used * Least
    local Index: number = 0

    Bar.Object.BackgroundTransparency = IsFull and 1 or 0

    for _, v: WindowTypes.Share in Shares do
        if v.Count <= 0 then
            continue
        end

        Index += 1

        local Piece: Frame = PieceOf(Bar, Index, v.Color)
        local Length: number = math.floor(Least + Free * v.Count / math.max(Total, 1))

        if IsFull and Index == Used then
            Length = Width - Left
        end

        Piece.BackgroundColor3 = v.Color
        Piece.Visible = true
        MovePiece(Bar, Index, Left, Length, Height, Move)
        Left += Length + Gap
    end

    for Position: number = Used + 1, #Bar.Pieces do
        Bar.Pieces[Position].Visible = false
        Bar.Goals[Position] = -1
    end
end

function Widgets.SharesOf(Counts: Types.Counts, IsLit: ((Types.Status) -> boolean)?): { WindowTypes.Share }
    local Shares: { WindowTypes.Share } = {}

    for _, v: Types.Status in Theme.Statuses do
        local Color: Color3 = Theme.Looks[v].Color

        if IsLit and not IsLit(v) then
            Color = Color:Lerp(Colors.Base, 0.7)
        end

        table.insert(Shares, {
            Color = Color,
            Count = Counts[v] or 0,
        })
    end

    return Shares
end

return Widgets
