local Catalog = require("@finalUNC/Core/Window/Catalog")
local Report = require("@finalUNC/Core/Report")
local Theme = require("@finalUNC/Core/Window/Theme")
local Types = require("@finalUNC/Types")
local Widgets = require("@finalUNC/Core/Window/Widgets")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type Block = WindowTypes.Block
type Check = WindowTypes.Check
type View = WindowTypes.View

type Style = {
    Weight: WindowTypes.Weight,
    Size: number,
    Color: Color3,
    Back: Color3?,
    Left: number,
    Top: number,
    Bottom: number,
}

type StyleName = "Fact" | "Limit" | "Plain" | "Row" | "Note" | "Expected" | "Got" | "Error" | "Fix"

type Content = {
    Style: StyleName,
    Caption: string,
    Value: unknown,
}

type Section = {
    State: Types.State?,
    Title: string,
}

local Details = {}

local Colors = Theme.Colors
local Small: number, Body: number = Theme.Small, Theme.Body
local CaptionWidth: number, CopyWidth: number = 86, 54
local Normal: WindowTypes.Weight, Loud: WindowTypes.Weight = "Body", "Strong"

local Sections: { Section } = {
    { State = "Failed", Title = "Failed checks" },
    { State = "NotRun", Title = "What this function must do" },
    { Title = "Checks" },
    { State = "Skipped", Title = "Skipped checks" },
    { State = "Passed", Title = "Passed checks" },
}

local StatusOf: { [Types.State]: Types.Status } = {
    Passed = "Working",
    Failed = "Broken",
    NotRun = "Missing",
    Skipped = "Skipped",
}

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

local function NewBlock(Parent: Instance, Order: number): Block
    local Value: TextLabel = Widgets.Paragraph(Parent, "Body", Small, Order, Colors.Text)

    Widgets.Round(Value, 6)

    return {
        Value = Value,
        Space = Widgets.Pad(Value, 0, 0, 0, 0),
        Caption = Widgets.Text(Value, "Body", Small, {}),
        Sign = Widgets.Text(Value, "Code", Small, {}),
    }
end

local function SetBlock(Block: Block, Name: StyleName, Caption: string, Value: unknown): ()
    local Style: Style, IsFix: boolean = Styles[Name], Name == "Fix"
    local Object: TextLabel, Space: UIPadding = Block.Value, Block.Space

    Object.Text = Widgets.Plain(Value)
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
    Widgets.SetFont(Object, Style.Weight)
    Widgets.SetFont(Block.Caption, IsFix and Loud or Normal)

    if IsFix then
        Widgets.Place(Block.Caption, 0, -24, 300, 18)
    else
        Widgets.Place(Block.Caption, -CaptionWidth, 0, CaptionWidth - 2, Small)
    end

    Widgets.Place(Block.Sign, -101, 0, 14, Small)
end

function Details.Build(View: View, Parent: Frame): ()
    local Object: ScrollingFrame = Widgets.Page(Parent)
    local Name: TextLabel = Widgets.Paragraph(Object, "Strong", Theme.Large, 1, Colors.Text)
    local Line: Frame = Widgets.Box(Object, {
        LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 26),
    })
    local Chip: TextLabel = Widgets.Text(Line, "Medium", Small, {
        BackgroundColor3 = Colors.Raise,
        LayoutOrder = 1,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 26),
    })
    local Purpose: TextLabel = Widgets.Paragraph(Object, "Body", Body, 4, Colors.Text)
    local Signature: TextLabel = Widgets.Paragraph(Object, "Code", Small, 5, Colors.Text)
    local Heads: { TextLabel } = {}

    Widgets.StackAcross(Line, 12)
    Widgets.Round(Chip, 6)
    Widgets.Pad(Chip, 30, 10, 0, 0)
    Widgets.Pad(Purpose, 0, 0, 2, 0)
    Signature.BackgroundTransparency = 0
    Signature.BackgroundColor3 = Colors.Base
    Widgets.Round(Signature, 6)
    Widgets.Pad(Signature, 14, 14, 10, 10)

    for Order: number = 1, #Sections do
        Heads[Order] = Widgets.Text(Object, "Medium", Small, {
            LayoutOrder = Order * 1000,
            TextYAlignment = Enum.TextYAlignment.Bottom,
            Size = UDim2.new(1, 0, 0, 24),
        })
    end

    View.Parts.Details = {
        Object = Object,
        Name = Name,
        Chip = Chip,
        ChipIcon = Widgets.NewIcon(Chip),
        Meta = Widgets.Text(Line, "Body", Small, {
            LayoutOrder = 2,
            TextColor3 = Colors.Muted,
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 26),
        }),
        CheckBar = Widgets.NewBar(Object, {
            LayoutOrder = 3,
            Size = UDim2.new(1, 0, 0, 5),
        }),
        Purpose = Purpose,
        Signature = Signature,
        Reason = NewBlock(Object, 6),
        Causes = NewBlock(Object, 7),
        FoundAs = NewBlock(Object, 8),
        Blind = NewBlock(Object, 9),
        Heads = Heads,
        Checks = {},
    }
end

local function NewCheck(View: View, Parent: Instance): Check
    local New: Check? = nil
    local Object: Frame = Widgets.Box(Parent, {
        BackgroundColor3 = Colors.Raise,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
    })
    local Head: TextButton = Widgets.Button(View, Object, {
        LayoutOrder = 0,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
    }, function(): ()
        if New then
            View.Opened[New.Position], View.Toggled = not New.IsOpen, New.Position
            View.IsPanelStale = true
        end
    end)

    Widgets.Round(Object, 6)
    Widgets.StackDown(Object, 6)

    local Check: Check = {
        Object = Object,
        Space = Widgets.Pad(Object, 14, 14, 0, 0),
        Head = Head,
        Edge = Widgets.Pad(Head, 24, 28, 7, 5),
        Icon = Widgets.NewIcon(Head),
        Sign = Widgets.NewSign(Head),
        Tag = Widgets.Text(Head, "Body", Small, {
            Position = UDim2.new(1, 6, 0, 1),
            Size = UDim2.fromOffset(84, Small),
            TextColor3 = Colors.Muted,
            TextXAlignment = Enum.TextXAlignment.Right,
        }),
        Copy = Widgets.Button(View, Head, {
            Name = "Copy check",
            Text = "Copy",
            BackgroundColor3 = Colors.Border,
            TextXAlignment = Enum.TextXAlignment.Center,
            Size = UDim2.fromOffset(CopyWidth, 22),
            Visible = false,
        }, function(): ()
            if New and New.Case then
                View:CopyCase(New.Case)
            end
        end),
        Blocks = {},
        IsOpen = false,
        Position = 0,
    }

    New = Check
    Widgets.Round(Check.Copy, 5)
    Widgets.Hover(View, Check.Copy, Colors.Border, Colors.Scroll)

    return Check
end

local function ReadContents(Case: Types.CaseResult, State: Types.State): { Content }
    local Contents: { Content } = {}

    local function Add(Style: StyleName, Caption: string, Value: unknown): ()
        table.insert(Contents, {
            Style = Style,
            Caption = Caption,
            Value = Value,
        })
    end

    if State ~= "Failed" or Case.Expected ~= Case.Expect then
        Add("Plain", "", Case.Expect)
    end

    if State == "Failed" then
        Add("Row", "Problem", Case.What)
        Add("Expected", "Expected", Case.Expected)
        Add("Got", "Got", Case.Got)

        if Case.Error then
            Add("Error", "Error", Case.Error)
        end

        Add("Fix", "How to fix", Case.Fix)
    elseif State == "NotRun" then
        Add("Fix", "How to implement", Case.Fix)
    elseif State == "Skipped" then
        Add("Row", "Reason", Case.Reason)
    end

    for _, v: string in Case.Notes do
        Add("Note", "Note", v)
    end

    return Contents
end

local function FillCheck(Check: Check, Case: Types.CaseResult, State: Types.State): ()
    local Contents: { Content } = Check.IsOpen and ReadContents(Case, State) or {}

    for Index: number, v: Content in Contents do
        if not Check.Blocks[Index] then
            Check.Blocks[Index] = NewBlock(Check.Object, Index)
        end

        SetBlock(Check.Blocks[Index], v.Style, v.Caption, v.Value)
    end

    for Index: number = #Contents + 1, #Check.Blocks do
        Check.Blocks[Index].Value.Visible = false
    end
end

local function OpensByItself(Record: Types.Record, Case: Types.CaseResult, State: Types.State): boolean
    return State == "Failed" or State == "NotRun" or State == "Skipped" and Case.Reason ~= Record.Reason
end

local function PaintCheck(
    View: View,
    Check: Check,
    Case: Types.CaseResult,
    State: Types.State,
    IsOpen: boolean,
    Position: number,
    Order: number
): ()
    local IsLoud: boolean = State == "Failed" or State == "NotRun"
    local IsEdgeCase: boolean = IsLoud and Case.Level == "Strict"
    local HasCopy: boolean, Side: number = IsLoud and IsOpen, IsOpen and 14 or 0
    local TagRoom: number = IsEdgeCase and 84 or 0
    local Room: number = 28 + TagRoom + (HasCopy and CopyWidth + 10 or 0)
    local Move: WindowTypes.Move? = nil

    if View.Toggled == Position then
        Move = function(Object: GuiObject, Goal: WindowTypes.Properties): ()
            View:Animate(Object, 0.14, Goal)
        end
    end

    Check.IsOpen, Check.Position, Check.Case = IsOpen, Position, Case
    Check.Copy.Visible = HasCopy
    Check.Copy.Position = UDim2.new(1, TagRoom + 10, 0, -2)
    Check.Object.Visible = true
    Check.Object.LayoutOrder = Order
    Check.Object.BackgroundTransparency = IsOpen and 0 or 1
    Check.Space.PaddingLeft = UDim.new(0, Side)
    Check.Space.PaddingRight = UDim.new(0, Side)
    Check.Space.PaddingTop = UDim.new(0, IsOpen and 4 or 0)
    Check.Space.PaddingBottom = UDim.new(0, Side)
    Check.Head.Text = Widgets.Line(Case.Name)
    Check.Head.TextSize = IsLoud and Body or Small
    Check.Tag.Text = IsEdgeCase and "Edge case" or ""
    Check.Edge.PaddingRight = UDim.new(0, Room)
    Widgets.SetFont(Check.Head, IsLoud and Loud or Normal)
    Widgets.DrawIcon(Check.Icon, State, -24, IsLoud and 3 or 1)
    Widgets.DrawSign(Check.Sign, IsOpen, 0, 4, Move)

    for _, v: Frame in Check.Sign do
        v.Position = UDim2.new(1, Room - 11 + v.Position.X.Offset, 0, v.Position.Y.Offset)
    end

    FillCheck(Check, Case, State)

    for _, v: Block in Move and Check.Blocks or {} do
        v.Value.TextTransparency = 0.8
        View:Animate(v.Value, 0.2, {
            TextTransparency = 0,
        })
    end
end

local function PaintTitle(View: View, Record: Types.Record): ()
    local Parts, Tally: WindowTypes.Tally = View.Parts.Details, View.Catalog.Tallies[Record]
    local Look: WindowTypes.Look = Theme.Looks[Record.Status]
    local Text: string = `{Tally.Passed} of {Tally.Total} checks passed`

    if Record.Status == "Missing" or Tally.Total == 0 then
        Text = "No check ran"
    end

    if View.PanelWidth >= 480 then
        Text = `{Text}    {string.format("%.2f", Record.Seconds)} s    {Record.Tier}`
    end

    if not Parts then
        return
    end

    Parts.Name.Text = Widgets.Line(Record.Name)
    Parts.Purpose.Text = Widgets.Plain(Record.Purpose)
    Parts.Signature.Text = Widgets.Plain(Record.Signature)
    Parts.Meta.Text = Text
    Parts.Chip.Text = Record.Status
    Parts.Chip.TextColor3 = Record.Status == "Waiting" and Colors.Muted or Look.Color
    Parts.Chip.BackgroundColor3 = Look.Back
    Widgets.DrawIcon(Parts.ChipIcon, Record.Status, -22, 6)
end

local function PaintBar(View: View, Record: Types.Record): ()
    local Parts, Counts: Types.Counts = View.Parts.Details, {}

    for _, v: Types.CaseResult in Record.Cases do
        local Status: Types.Status? = StatusOf[Catalog.StateOf(Record, v)]

        if Status then
            Counts[Status] = (Counts[Status] or 0) + 1
        end
    end

    if Parts then
        Widgets.FillBar(Parts.CheckBar, View.PanelWidth - 43, 5, #Record.Cases, Widgets.SharesOf(Counts))
    end
end

local function PaintFact(Block: Block, Style: StyleName, Caption: string, Value: string?): ()
    Block.Value.Visible = false

    if Value then
        SetBlock(Block, Style, Caption, Value)
    end
end

local function PaintFacts(View: View, Record: Types.Record): ()
    local Parts, OtherName: string? = View.Parts.Details, Record.FoundAs

    if not Parts then
        return
    end

    if OtherName == Record.Name then
        OtherName = nil
    end

    PaintFact(Parts.Reason, "Fact", "Reason", Record.Reason)
    PaintFact(Parts.Causes, "Fact", "Fix first", Report.DescribeCauses(Record))
    PaintFact(Parts.FoundAs, "Fact", "Found as", OtherName)
    PaintFact(Parts.Blind, "Limit", "Not proven", Record.Blind)
end

local function PaintChecks(View: View, Record: Types.Record): ()
    local Parts, IsSettled: boolean, Used: number = View.Parts.Details, Catalog.IsSettled(Record), 0

    if not Parts then
        return
    end

    for Order: number, Section: Section in Sections do
        local Count: number = 0

        for Position: number, Case: Types.CaseResult in Record.Cases do
            local State: Types.State, IsOpen: boolean? = Catalog.StateOf(Record, Case), View.Opened[Position]

            if Section.State ~= (IsSettled and State or nil) then
                continue
            end

            if IsOpen == nil then
                IsOpen = OpensByItself(Record, Case, State)
            end

            Used += 1
            Count += 1

            if not Parts.Checks[Used] then
                Parts.Checks[Used] = NewCheck(View, Parts.Object)
            end

            PaintCheck(View, Parts.Checks[Used], Case, State, IsOpen == true, Position, Order * 1000 + Count)
        end

        Parts.Heads[Order].Visible = Count > 0
        Parts.Heads[Order].Text = `{Section.Title}  {Count}`
    end

    for Index: number = Used + 1, #Parts.Checks do
        Parts.Checks[Index].Object.Visible = false
    end

    View.Toggled = nil
end

function Details.Paint(View: View): ()
    local Record: Types.Record? = View.Selected

    if not Record then
        return
    end

    PaintTitle(View, Record)
    PaintBar(View, Record)
    PaintFacts(View, Record)
    PaintChecks(View, Record)
end

return Details
