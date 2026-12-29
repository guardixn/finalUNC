local Theme: {[string]: any} = Import("Core/Window/Theme")
local Widgets: {[string]: any} = Import("Core/Window/Widgets")
local Catalog: {[string]: any} = Import("Core/Window/Catalog")

type Style = {
    Weight: string,
    Size: number,
    Color: Color3,
    Back: Color3?,
    Left: number,
    Top: number,
    Bottom: number
}

local Details: {[string]: any} = {}

local Colors: {[string]: Color3} = Theme.Colors
local Small: number, Body: number = Theme.Small, Theme.Body
local CaptionWidth: number = 86

local Sections: {{string}} = {
    {"Failed", "Failed checks"},
    {"NotRun", "What this function must do"},
    {"Live", "Checks"},
    {"Skipped", "Skipped checks"},
    {"Passed", "Passed checks"}
}

local function NewStyle(Weight: string, Size: number, Color: Color3, Back: Color3?, Left: number, Top: number, Bottom: number): Style
    return {
        Weight = Weight,
        Size = Size,
        Color = Color,
        Back = Back,
        Left = Left,
        Top = Top,
        Bottom = Bottom
    }
end

local Styles: {[string]: Style} = {
    Fact = NewStyle("Body", Small, Colors.Text, nil, CaptionWidth, 0, 1),
    Limit = NewStyle("Body", Small, Colors.Muted, nil, CaptionWidth, 0, 1),
    Plain = NewStyle("Body", Small, Colors.Muted, nil, 24, 0, 0),
    Row = NewStyle("Body", Small, Colors.Text, nil, 110, 0, 1),
    Note = NewStyle("Body", Small, Colors.Muted, nil, 110, 2, 0),
    Expected = NewStyle("Code", Small, Colors.Text, Colors.GreenBack, 110, 7, 7),
    Got = NewStyle("Code", Small, Colors.Text, Colors.RedBack, 110, 7, 7),
    Error = NewStyle("Code", Small, Colors.Text, Colors.Base, 110, 7, 7),
    Fix = NewStyle("Medium", Body, Colors.Text, Colors.AccentBack, 24, 34, 12)
}

local function NewBlock(Parent: any, Order: number): any
    local Block: any = {}

    Block.Value = Widgets.Paragraph(Parent, "Body", Small, Order, Colors.Text)
    Block.Space = Widgets.Pad(Block.Value, 0, 0, 0, 0)
    Block.Caption = Widgets.Text(Block.Value, "Body", Small, {})
    Block.Sign = Widgets.Text(Block.Value, "Code", Small, {})
    Widgets.Round(Block.Value, 6)

    return Block
end

local function SetBlock(Block: any, Kind: string, Caption: string, Value: any): ()
    local Style: Style, IsFix: boolean = Styles[Kind], Kind == "Fix"
    local Object: any, Space: any = Block.Value, Block.Space

    Object.Text = Widgets.Plain(Value)
    Object.FontFace = Theme.Fonts[Style.Weight]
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
    Block.Caption.FontFace = Theme.Fonts[IsFix and "Strong" or "Body"]
    Block.Caption.TextColor3 = IsFix and Colors.AccentText or Colors.Muted
    Block.Sign.Text = Kind == "Expected" and "+" or Kind == "Got" and "-" or ""
    Block.Sign.TextColor3 = Kind == "Got" and Colors.Red or Colors.Green

    if IsFix then
        Widgets.Place(Block.Caption, 0, -24, 300, 18)
    else
        Widgets.Place(Block.Caption, -CaptionWidth, 0, CaptionWidth - 2, Small)
    end

    Widgets.Place(Block.Sign, -101, 0, 14, Small)
end

local function BuildTitle(View: any): ()
    local Parts: any = View.Parts

    Parts.Name = Widgets.Paragraph(Parts.Details, "Strong", Theme.Large, 1, Colors.Text)

    local Meta: any = Widgets.Box(Parts.Details, {
        LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 26)
    })

    Widgets.Stack(Meta, "Horizontal", 12)
    Parts.Chip = Widgets.Text(Meta, "Medium", Small, {
        BackgroundColor3 = Colors.Raise,
        LayoutOrder = 1,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 26)
    })
    Widgets.Round(Parts.Chip, 6)
    Widgets.Pad(Parts.Chip, 30, 10, 0, 0)
    Parts.ChipIcon = Widgets.NewIcon(Parts.Chip)
    Parts.Meta = Widgets.Text(Meta, "Body", Small, {
        LayoutOrder = 2,
        TextColor3 = Colors.Muted,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 26)
    })
    Parts.CheckBar = Widgets.NewBar(Parts.Details, {
        LayoutOrder = 3,
        Size = UDim2.new(1, 0, 0, 5)
    })
end

function Details.Build(View: any): ()
    local Parts: any = View.Parts

    Parts.Details = Widgets.Page(Parts.Panel)
    BuildTitle(View)
    Parts.Purpose = Widgets.Paragraph(Parts.Details, "Body", Body, 4, Colors.Text)
    Widgets.Pad(Parts.Purpose, 0, 0, 2, 0)
    Parts.Signature = Widgets.Paragraph(Parts.Details, "Code", Small, 5, Colors.Text)
    Parts.Signature.BackgroundTransparency = 0
    Parts.Signature.BackgroundColor3 = Colors.Base
    Widgets.Round(Parts.Signature, 6)
    Widgets.Pad(Parts.Signature, 14, 14, 10, 10)
    Parts.Reason = NewBlock(Parts.Details, 6)
    Parts.FoundAs = NewBlock(Parts.Details, 7)
    Parts.Blind = NewBlock(Parts.Details, 8)
    View.Heads, View.Checks = {}, {}

    for Order: number, v: {string} in Sections do
        View.Heads[v[1]] = Widgets.Text(Parts.Details, "Medium", Small, {
            LayoutOrder = Order * 1000,
            TextYAlignment = Enum.TextYAlignment.Bottom,
            Size = UDim2.new(1, 0, 0, 24)
        })
    end
end

local function NewCheck(View: any): any
    local Check: any = {
        Blocks = {}
    }

    Check.Object = Widgets.Box(View.Parts.Details, {
        BackgroundColor3 = Colors.Raise,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0)
    })
    Widgets.Round(Check.Object, 6)
    Widgets.Stack(Check.Object, "Vertical", 6)
    Check.Space = Widgets.Pad(Check.Object, 14, 14, 0, 0)
    Check.Head = Widgets.Button(View, Check.Object, {
        LayoutOrder = 0,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0)
    }, function(): ()
        View.Opened[Check.Position] = not Check.IsOpen
        View.IsPanelStale = true
    end)
    Check.Edge = Widgets.Pad(Check.Head, 24, 28, 7, 5)
    Check.Icon = Widgets.NewIcon(Check.Head)
    Check.Sign = Widgets.NewSign(Check.Head)
    Check.Tag = Widgets.Text(Check.Head, "Body", Small, {
        Position = UDim2.new(1, 6, 0, 1),
        Size = UDim2.fromOffset(84, Small),
        TextColor3 = Colors.Muted,
        TextXAlignment = Enum.TextXAlignment.Right
    })
    table.insert(View.Checks, Check)

    return Check
end

local function ReadBlocks(Case: any, State: string): {{any}}
    local Blocks: {{any}} = {}

    if State ~= "Failed" or Case.Expected ~= Case.Expect then
        table.insert(Blocks, {"Plain", "", Case.Expect})
    end

    if State == "Failed" then
        table.insert(Blocks, {"Row", "Problem", Case.What})
        table.insert(Blocks, {"Expected", "Expected", Case.Expected})
        table.insert(Blocks, {"Got", "Got", Case.Got})

        if Case.Error then
            table.insert(Blocks, {"Error", "Error", Case.Error})
        end

        table.insert(Blocks, {"Fix", "How to fix", Case.Fix})
    elseif State == "NotRun" then
        table.insert(Blocks, {"Fix", "How to implement", Case.Fix})
    elseif State == "Skipped" then
        table.insert(Blocks, {"Row", "Reason", Case.Reason})
    end

    for _, v: any in Case.Notes do
        table.insert(Blocks, {"Note", "Note", v})
    end

    return Blocks
end

local function FillCheck(Check: any, Case: any, State: string): ()
    local Blocks: {{any}} = Check.IsOpen and ReadBlocks(Case, State) or {}

    for Index: number, v: {any} in Blocks do
        if not Check.Blocks[Index] then
            Check.Blocks[Index] = NewBlock(Check.Object, Index)
        end

        SetBlock(Check.Blocks[Index], v[1], v[2], v[3])
    end

    for Index: number = #Blocks + 1, #Check.Blocks do
        Check.Blocks[Index].Value.Visible = false
    end
end

local function PaintCheck(View: any, Check: any, Case: any, State: string, Position: number, Order: number): ()
    local IsLoud: boolean = State == "Failed" or State == "NotRun"
    local IsEdgeCase: boolean = IsLoud and Case.Level == "Strict"
    local Room: number, IsOpen: boolean? = IsEdgeCase and 112 or 28, View.Opened[Position]

    if IsOpen == nil then
        IsOpen = IsLoud or State == "Skipped" and Case.Reason ~= View.Selected.Reason
    end

    Check.IsOpen, Check.Position = IsOpen, Position
    Check.Object.Visible = true
    Check.Object.LayoutOrder = Order
    Check.Object.BackgroundTransparency = IsOpen and 0 or 1
    Check.Space.PaddingLeft = UDim.new(0, IsOpen and 14 or 0)
    Check.Space.PaddingRight = UDim.new(0, IsOpen and 14 or 0)
    Check.Space.PaddingTop = UDim.new(0, IsOpen and 4 or 0)
    Check.Space.PaddingBottom = UDim.new(0, IsOpen and 14 or 0)
    Check.Head.Text = Widgets.Line(Case.Name)
    Check.Head.FontFace = Theme.Fonts[IsLoud and "Strong" or "Body"]
    Check.Head.TextSize = IsLoud and Body or Small
    Check.Tag.Text = IsEdgeCase and "Edge case" or ""
    Check.Edge.PaddingRight = UDim.new(0, Room)
    Widgets.DrawIcon(Check.Icon, State, -24, IsLoud and 3 or 1)
    Widgets.DrawSign(Check.Sign, IsOpen, 0, 4)

    for _, v: any in Check.Sign do
        v.Position = UDim2.new(1, Room - 11 + v.Position.X.Offset, 0, v.Position.Y.Offset)
    end

    FillCheck(Check, Case, State)
end

local function PaintTitle(View: any, Record: any): ()
    local Parts: any, Tally: any = View.Parts, View.Catalog.Tallies[Record]
    local Look: any = Theme.Looks[Record.Status]
    local Text: string = `{Tally[1]} of {Tally[2]} checks passed`

    if Record.Status == "Missing" or Tally[2] == 0 then
        Text = "No check ran"
    end

    if View.PanelWidth >= 480 then
        Text = `{Text}    {string.format("%.2f", Record.Seconds)} s    {Record.Tier}`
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

local function PaintBar(View: any, Record: any): ()
    local Counts: {[string]: number} = {}
    local Names: {[string]: string} = {
        Passed = "Working",
        Failed = "Broken",
        NotRun = "Missing",
        Skipped = "Skipped"
    }

    for _, v: any in Record.Cases do
        local Name: string? = Names[Catalog.StateOf(Record, v)]

        if Name then
            Counts[Name] = (Counts[Name] or 0) + 1
        end
    end

    Widgets.FillBar(View.Parts.CheckBar, View.PanelWidth - 43, 5, #Record.Cases, Widgets.StatusParts(Counts))
end

local function PaintFacts(View: any, Record: any): ()
    local Parts: any = View.Parts
    local Facts: {{any}} = {
        {"Reason", "Fact", "Reason", Record.Reason},
        {"FoundAs", "Fact", "Found as", Record.FoundAs ~= Record.Name and Record.FoundAs or nil},
        {"Blind", "Limit", "Not proven", Record.Blind}
    }

    for _, v: {any} in Facts do
        Parts[v[1]].Value.Visible = false

        if v[4] then
            SetBlock(Parts[v[1]], v[2], v[3], v[4])
        end
    end
end

local function PaintChecks(View: any, Record: any): ()
    local IsSettled: boolean, Used: number = Catalog.IsSettled(Record), 0

    for Order: number, Section: {string} in Sections do
        local Count: number = 0

        for Position: number, Case: any in Record.Cases do
            local State: string = Catalog.StateOf(Record, Case)

            if (IsSettled and State or "Live") ~= Section[1] then
                continue
            end

            Used += 1
            Count += 1
            PaintCheck(View, View.Checks[Used] or NewCheck(View), Case, State, Position, Order * 1000 + Count)
        end

        View.Heads[Section[1]].Visible = Count > 0
        View.Heads[Section[1]].Text = `{Section[2]}  {Count}`
    end

    for Index: number = Used + 1, #View.Checks do
        View.Checks[Index].Object.Visible = false
    end
end

function Details.Paint(View: any): ()
    local Record: any = View.Selected

    PaintTitle(View, Record)
    PaintBar(View, Record)
    PaintFacts(View, Record)
    PaintChecks(View, Record)
end

return Details