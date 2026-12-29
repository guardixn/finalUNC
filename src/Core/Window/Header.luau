local Frame = require("@finalUNC/Core/Window/Frame")
local Theme = require("@finalUNC/Core/Window/Theme")
local Types = require("@finalUNC/Types")
local Widgets = require("@finalUNC/Core/Window/Widgets")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type View = WindowTypes.View

type Fact = {
    Caption: string,
    Value: string,
}

local Header = {}

local Colors = Theme.Colors
local Small: number, Body: number = Theme.Small, Theme.Body
local FactCount: number = 6
local FactRoom: { number } = { 0, 0, 0, 1080, 0, 900 }

local function BuildScore(View: View, Parent: Frame): ()
    local Object: Frame = Widgets.Box(Parent, {
        ClipsDescendants = true,
    })

    Widgets.StackAcross(Object, 14)

    local Score = {
        Object = Object,
        Value = Widgets.Text(Object, "Strong", Theme.Huge, {
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 44),
        }),
        Note = Widgets.Text(Object, "Body", Small, {
            TextColor3 = Colors.Muted,
            TextYAlignment = Enum.TextYAlignment.Bottom,
            LayoutOrder = 1,
            Size = UDim2.fromOffset(52, 34),
        }),
        Facts = {},
    }

    for Order: number = 1, FactCount do
        local Caption: TextLabel = Widgets.Text(Object, "Body", Small, {
            LayoutOrder = Order + 1,
            TextColor3 = Colors.Muted,
            TextYAlignment = Enum.TextYAlignment.Top,
            Size = UDim2.fromOffset(78, 40),
        })

        Score.Facts[Order] = {
            Caption = Caption,
            Value = Widgets.Text(Caption, "Strong", Body, {
                TextYAlignment = Enum.TextYAlignment.Bottom,
                Size = UDim2.fromScale(1, 1),
            }),
        }
    end

    View.Parts.Score = Score
end

local function BuildActions(View: View, Parent: Frame): ()
    local Object: Frame = Widgets.Box(Parent, {
        ZIndex = 4,
    })
    local Stack: UIListLayout = Widgets.StackAcross(Object, 8, Enum.HorizontalAlignment.Right)

    Widgets.Action(View, Object, 1, "Copy report", true, function(): ()
        View:Copy(View.Settings.FullText, "the full report")
    end)
    View.Parts.Actions = {
        Object = Object,
        Stack = Stack,
        RunFailed = Widgets.Action(View, Object, 2, "Run failed", false, function(): ()
            View:RunFailures()
        end),
        RunAll = Widgets.Action(View, Object, 3, "Run all", false, function(): ()
            View:Rerun(View.Settings.Records)
        end),
    }
end

local function BuildProgress(View: View, Parent: Frame): ()
    local Total: WindowTypes.Bar = Widgets.NewBar(Parent, {})
    local Brief: TextLabel = Widgets.Text(Parent, "Body", Small, {
        TextColor3 = Colors.Muted,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local Now: TextLabel = Widgets.Text(Parent, "Body", Small, {
        TextColor3 = Colors.Muted,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local Legend: Frame = Widgets.Box(Parent, {})
    local Items: { [Types.Status]: TextButton } = {}

    Widgets.StackAcross(Legend, 18)

    local function AddItem(Order: number, Status: Types.Status, Filter: WindowTypes.Filter): ()
        local Item: TextButton = Widgets.Button(View, Legend, {
            Name = `Legend {Status}`,
            LayoutOrder = Order,
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 22),
        }, function(): ()
            if View.Filter == Filter then
                View:SetFilter("All")
            else
                View:SetFilter(Filter)
            end
        end)

        Widgets.Pad(Item, 21, 0, 0, 0)
        Widgets.DrawIcon(Widgets.NewIcon(Item), Status, -21, 4)
        Items[Status] = Item
    end

    AddItem(1, "Working", "Working")
    AddItem(2, "Partial", "Partial")
    AddItem(3, "Broken", "Broken")
    AddItem(4, "Missing", "Missing")
    AddItem(5, "Skipped", "Skipped")
    View.Parts.Progress = {
        Total = Total,
        Brief = Brief,
        Now = Now,
        Legend = Legend,
        Items = Items,
    }
end

local function BuildStrip(View: View): ()
    local Object: Frame = Widgets.Box(View.Root, {
        BackgroundColor3 = Colors.Raise,
        ZIndex = 3,
        Visible = false,
    })

    Widgets.Round(Object, 6)
    View.Parts.Strip = {
        Object = Object,
        Icon = Widgets.NewIcon(Object),
        Text = Widgets.Text(Object, "Body", Small, {
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.AtEnd,
        }),
    }
    Widgets.Round(
        Widgets.Button(View, Object, {
            Text = "Dismiss",
            BackgroundColor3 = Colors.Border,
            TextXAlignment = Enum.TextXAlignment.Center,
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -6, 0.5, 0),
            Size = UDim2.fromOffset(80, 26),
        }, function(): ()
            View.FirstNotice += 1
            View.IsLayoutStale = true
        end),
        6
    )
end

function Header.Build(View: View): ()
    local Object: Frame = Widgets.Box(View.Root, {})

    View.Parts.Header = Object
    View:Listen(Object.InputBegan, function(Input: InputObject): ()
        Frame.Grab(View, Input, "Move")
    end)
    View:Guard("score", BuildScore, Object)
    View:Guard("actions", BuildActions, Object)
    View:Guard("progress bar", BuildProgress, Object)
    View:Guard("notice strip", BuildStrip)
end

local function TopOf(View: View, IsShown: boolean): number
    if not IsShown then
        return Frame.MiniHeight
    elseif View.IsNarrow then
        return 146
    end

    return View.IsCompact and 80 or 144
end

local function ArrangeScore(View: View): ()
    local Score, IsWide: boolean = View.Parts.Score, View.Width >= 900

    if not Score then
        return
    end

    Score.Object.Visible = View:Shows("List") and not View.IsCompact

    if View.IsCompact then
        return
    end

    Widgets.Place(Score.Object, 20, 40, View.Width - 330, 48)
    Score.Note.Visible = IsWide

    for Order: number, v in Score.Facts do
        v.Caption.Visible = View.Width >= FactRoom[Order]
        v.Caption.Size = UDim2.fromOffset((IsWide and 78 or 62) + (Order == 5 and 18 or 0), 40)
    end
end

local function ArrangeActions(View: View): ()
    local Actions = View.Parts.Actions

    if not Actions then
        return
    end

    Actions.Object.Visible = View:Shows("List")
    Actions.Stack.HorizontalAlignment = View.IsNarrow and Enum.HorizontalAlignment.Left
        or Enum.HorizontalAlignment.Right

    if View.IsNarrow then
        Widgets.Place(Actions.Object, 12, 43, View.Width - 24, 30)
    elseif View.IsCompact then
        Widgets.Place(Actions.Object, View.Width - 454, 5, 310, 30)
    else
        Widgets.Place(Actions.Object, View.Width - 330, 49, 310, 30)
    end
end

local function ArrangeProgress(View: View): ()
    local Progress = View.Parts.Progress
    local Left: number, Top: number, Width: number = 20, 98, View.Width - 40

    if View.IsMinimized then
        Left, Top, Width = 14, Frame.BarHeight - 2, math.min(View.Width, Frame.MiniWidth) - 28
    elseif View.IsCompact then
        Left, Top, Width = 12, View.IsNarrow and 82 or 42, View.Width - 24
    end

    View.TotalWidth, View.TotalHeight = Width, View.IsMinimized and 3 or 10

    if not Progress then
        return
    end

    Widgets.Place(Progress.Total.Object, Left, Top, Width, View.TotalHeight)
    Widgets.Place(Progress.Brief, Left, Top + 15, Width, View.IsNarrow and 44 or 22)
    Widgets.Place(Progress.Legend, Left, Top + 14, Width, 22)
    Widgets.Place(Progress.Now, Left + 560, Top + 15, Width - 560, 20)
    Progress.Brief.Visible = View.IsCompact and not View.IsMinimized
    Progress.Legend.Visible = not View.IsCompact and not View.IsMinimized
    Progress.Now.Visible = Progress.Legend.Visible
end

local function ArrangeStrip(View: View): ()
    local Strip = View.Parts.Strip
    local Total: number, First: number = #View.Notices, View.FirstNotice
    local IsShown: boolean = First <= Total and not View.IsMinimized

    if not Strip then
        return
    end

    Strip.Object.Visible = IsShown

    if not IsShown then
        return
    end

    local Prefix: string = Total == 1 and "" or `{First} of {Total}: `
    local Text: string = `{Prefix}{Widgets.Line(View.Notices[First])}`
    local Lines: number = math.clamp(math.ceil(Widgets.Measure(Text) * 1.1 / (View.Width - 164)), 1, 6)
    local Height: number = Lines * Small + 21

    Strip.Text.Text = Text
    Widgets.Place(Strip.Object, 12, View.Top, View.Width - 24, Height)
    Widgets.Place(Strip.Text, 38, 0, View.Width - 164, Height)
    Widgets.DrawIcon(Strip.Icon, "Notice", 14, math.floor(Height / 2) - 7)
    View.Top += Height + 8
end

function Header.Arrange(View: View): ()
    local Object: Frame?, IsShown: boolean = View.Parts.Header, View:Shows("List")

    View.Top = TopOf(View, IsShown)

    if Object then
        Object.Visible = IsShown or View.IsMinimized
        Widgets.Place(Object, 0, 0, View.Width, View.Top)
    end

    View:Guard("score", ArrangeScore)
    View:Guard("actions", ArrangeActions)
    View:Guard("progress bar", ArrangeProgress)
    View:Guard("notice strip", ArrangeStrip)
end

local function NewFact(Caption: string, Value: string): Fact
    return {
        Caption = Caption,
        Value = Value,
    }
end

local function ReadFacts(View: View): { Fact }
    local Summary: Types.Summary? = View.Summary

    if not Summary or not View:IsReady() then
        return {
            NewFact("Done", `{View.Done}/{View.Total}`),
            NewFact("Time", string.format("%.1f s", os.clock() - View.Started)),
        }
    end

    return {
        NewFact("Standard", Summary.HasStandard and `{Summary.StandardScore}%` or "-"),
        NewFact("Extended", Summary.HasExtended and `{Summary.ExtendedScore}%` or "-"),
        NewFact("Security", Summary.HasSecurity and `{Summary.SecurityScore}%` or "-"),
        NewFact("Optional", Summary.OptionalFound > 0 and `{Summary.OptionalWorking}/{Summary.OptionalFound}` or "-"),
        NewFact("Checks", `{Summary.ChecksPassed}/{Summary.ChecksRun}`),
        NewFact("Time", string.format("%.1f s", Summary.Seconds)),
    }
end

local function ReadScore(View: View): string
    local Summary: Types.Summary? = View.Summary

    if not Summary or not View:IsReady() then
        return `{math.floor(View.Done / math.max(View.Total, 1) * 100)}%`
    end

    return Summary.HasScore and `{Summary.Score}%` or "-"
end

local function PaintScore(View: View): ()
    local Parts: WindowTypes.Parts, IsReady: boolean = View.Parts, View:IsReady()
    local Text: string, Facts: { Fact }, Brief: { string } = ReadScore(View), ReadFacts(View), {}

    for _, v: Fact in Facts do
        table.insert(Brief, `{v.Caption} {v.Value}`)
    end

    if not IsReady then
        table.insert(Brief, Widgets.Line(View:DescribeTest() or ""))
    end

    if Parts.Bar then
        Parts.Bar.Brief.Text = Text
    end

    if Parts.Progress then
        Parts.Progress.Brief.Text = table.concat(Brief, "    ")
    end

    if not Parts.Score then
        return
    end

    Parts.Score.Value.Text = Text
    Parts.Score.Note.Text = IsReady and "score" or "tested"

    for Order: number, v in Parts.Score.Facts do
        local Fact: Fact = Facts[Order] or NewFact("", "")

        v.Caption.Text, v.Value.Text = Fact.Caption, Fact.Value
    end
end

local function PaintRunButtons(View: View): ()
    local Actions, Tools = View.Parts.Actions, View.Parts.Tools
    local Transparency: number = View.IsRunning and 0.55 or 0

    if Actions then
        Actions.RunFailed.TextTransparency, Actions.RunAll.TextTransparency = Transparency, Transparency
    end

    if Tools then
        Tools.RunOne.TextTransparency = Transparency
    end
end

local function PaintProgress(View: View): ()
    local Progress, Summary: Types.Summary? = View.Parts.Progress, View.Summary

    if not Progress then
        return
    end

    if not Summary or not View:IsReady() then
        local Name: string?, Check: string? = View:DescribeTest()

        Widgets.FillBar(Progress.Total, View.TotalWidth, View.TotalHeight, View.Total, {
            {
                Color = Colors.Accent,
                Count = View.Done,
            },
        })
        Progress.Now.Text = Name and `{Widgets.Line(Name)}: {Widgets.Line(Check)}` or ""
        return
    end

    local Shares: { WindowTypes.Share } = Widgets.SharesOf(View.Catalog.Counts, function(Status: Types.Status): boolean
        return View:IsLit(Status)
    end)

    Widgets.FillBar(Progress.Total, View.TotalWidth, View.TotalHeight, #View.Settings.Records, Shares)
    Progress.Now.Text = View.SavedPath and `Saved in workspace/{Widgets.Line(View.SavedPath)}` or ""

    if View.Width < 900 then
        Progress.Now.Text = string.format("%.1f s", Summary.Seconds)
    end
end

local function PaintLegend(View: View): ()
    local Progress = View.Parts.Progress

    if not Progress then
        return
    end

    for Status: Types.Status, Item: TextButton in Progress.Items do
        local Count: number = View.Catalog.Counts[Status] or 0

        Item.Text = `{Count} {string.lower(Status)}`
        Item.TextColor3 = View:IsLit(Status) and Count > 0 and Colors.Text or Colors.Muted
    end
end

function Header.Paint(View: View): ()
    View:Guard("score", PaintScore)
    View:Guard("actions", PaintRunButtons)
    View:Guard("progress bar", PaintProgress)
    View:Guard("legend", PaintLegend)
end

return Header
