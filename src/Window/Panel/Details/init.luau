local Bars = require("@finalUNC/Window/Widgets/Bars")
local Blocks = require("@finalUNC/Window/Panel/Details/Blocks")
local Catalog = require("@finalUNC/Window/Catalog")
local Causes = require("@finalUNC/Report/Causes")
local CheckList = require("@finalUNC/Window/Panel/Details/CheckList")
local Icons = require("@finalUNC/Window/Widgets/Icons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Pages = require("@finalUNC/Window/Widgets/Pages")
local Strings = require("@finalUNC/Window/Widgets/Strings")
local Theme = require("@finalUNC/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type Block = WindowTypes.Block
type View = WindowTypes.View

type Section = {
    State: Types.State?,
    Title: string,
}

local Details = {}

local Colors = Theme.Colors
local Small: number, Body: number = Theme.Small, Theme.Body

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

function Details.Build(View: View, Parent: Frame): ()
    local Object: ScrollingFrame = Pages.New(Parent)
    local Name: TextLabel = Objects.Paragraph(Object, "Strong", Theme.Large, 1, Colors.Text)
    local Line: Frame = Objects.Box(Object, {
        LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 26),
    })
    local Chip: TextLabel = Objects.Text(Line, "Medium", Small, {
        BackgroundColor3 = Colors.Raise,
        LayoutOrder = 1,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 26),
    })
    local Purpose: TextLabel = Objects.Paragraph(Object, "Body", Body, 4, Colors.Text)
    local Signature: TextLabel = Objects.Paragraph(Object, "Code", Small, 5, Colors.Text)
    local Heads: { TextLabel } = {}

    Layout.StackAcross(Line, 12)
    Layout.Round(Chip, 6)
    Layout.Pad(Chip, 30, 10, 0, 0)
    Layout.Pad(Purpose, 0, 0, 2, 0)
    Signature.BackgroundTransparency = 0
    Signature.BackgroundColor3 = Colors.Base
    Layout.Round(Signature, 6)
    Layout.Pad(Signature, 14, 14, 10, 10)

    for Order: number = 1, #Sections do
        Heads[Order] = Objects.Text(Object, "Medium", Small, {
            LayoutOrder = Order * 1000,
            TextYAlignment = Enum.TextYAlignment.Bottom,
            Size = UDim2.new(1, 0, 0, 24),
        })
    end

    View.Parts.Details = {
        Object = Object,
        Name = Name,
        Chip = Chip,
        ChipIcon = Icons.New(Chip),
        Meta = Objects.Text(Line, "Body", Small, {
            LayoutOrder = 2,
            TextColor3 = Colors.Muted,
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 26),
        }),
        CheckBar = Bars.New(Object, {
            LayoutOrder = 3,
            Size = UDim2.new(1, 0, 0, 5),
        }),
        Purpose = Purpose,
        Signature = Signature,
        Reason = Blocks.New(Object, 6),
        Causes = Blocks.New(Object, 7),
        FoundAs = Blocks.New(Object, 8),
        Blind = Blocks.New(Object, 9),
        Heads = Heads,
        Checks = {},
    }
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

    Parts.Name.Text = Strings.Line(Record.Name)
    Parts.Purpose.Text = Strings.Plain(Record.Purpose)
    Parts.Signature.Text = Strings.Plain(Record.Signature)
    Parts.Meta.Text = Text
    Parts.Chip.Text = Record.Status
    Parts.Chip.TextColor3 = Record.Status == "Waiting" and Colors.Muted or Look.Color
    Parts.Chip.BackgroundColor3 = Look.Back
    Icons.Draw(Parts.ChipIcon, Record.Status, -22, 6)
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
        Bars.Fill(Parts.CheckBar, View.PanelWidth - 43, 5, #Record.Cases, Bars.SharesOf(Counts))
    end
end

local function PaintFact(Block: Block, Style: Blocks.StyleName, Caption: string, Value: string?): ()
    Block.Value.Visible = false

    if Value then
        Blocks.Set(Block, Style, Caption, Value)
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
    PaintFact(Parts.Causes, "Fact", "Fix first", Causes.Describe(Record))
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
                IsOpen = CheckList.OpensByItself(Record, Case, State)
            end

            Used += 1
            Count += 1

            if not Parts.Checks[Used] then
                Parts.Checks[Used] = CheckList.New(View, Parts.Object)
            end

            CheckList.Paint(View, Parts.Checks[Used], Case, State, IsOpen == true, Position, Order * 1000 + Count)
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
