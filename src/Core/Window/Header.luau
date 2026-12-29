local Theme: {[string]: any} = Import("Core/Window/Theme")
local Widgets: {[string]: any} = Import("Core/Window/Widgets")
local Frame: {[string]: any} = Import("Core/Window/Frame")

local Header: {[string]: any} = {}

local Colors: {[string]: Color3} = Theme.Colors
local Small: number, Body: number = Theme.Small, Theme.Body

local function BuildScore(View: any): ()
    local Parts: any = View.Parts

    Parts.Scores = Widgets.Box(Parts.Header, {
        ClipsDescendants = true
    })
    Widgets.Stack(Parts.Scores, "Horizontal", 14)
    Parts.Score = Widgets.Text(Parts.Scores, "Strong", Theme.Huge, {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 44)
    })
    Parts.ScoreNote = Widgets.Text(Parts.Scores, "Body", Small, {
        TextColor3 = Colors.Muted,
        TextYAlignment = Enum.TextYAlignment.Bottom,
        LayoutOrder = 1,
        Size = UDim2.fromOffset(52, 34)
    })
    Parts.Values = {}

    for Order: number = 1, 5 do
        local Caption: any = Widgets.Text(Parts.Scores, "Body", Small, {
            LayoutOrder = Order + 1,
            TextColor3 = Colors.Muted,
            TextYAlignment = Enum.TextYAlignment.Top,
            Size = UDim2.fromOffset(78, 40)
        })

        Parts.Values[Order] = {
            Caption = Caption,
            Value = Widgets.Text(Caption, "Strong", Body, {
                TextYAlignment = Enum.TextYAlignment.Bottom,
                Size = UDim2.fromScale(1, 1)
            })
        }
    end
end

local function BuildActions(View: any): ()
    local Parts: any = View.Parts

    Parts.Actions = Widgets.Box(Parts.Header, {
        ZIndex = 4
    })
    Parts.ActionStack = Widgets.Stack(Parts.Actions, "Horizontal", 8, "Right")
    Widgets.Action(View, Parts.Actions, 1, "Copy report", true, function(): ()
        View:Copy(View.Settings.FullText, "the full report")
    end)
    Parts.RunFailed = Widgets.Action(View, Parts.Actions, 2, "Run failed", false, function(): ()
        View:RunFailures()
    end)
    Parts.RunAll = Widgets.Action(View, Parts.Actions, 3, "Run all", false, function(): ()
        View:Rerun(View.Settings.Records)
    end)
end

local function BuildProgress(View: any): ()
    local Parts: any = View.Parts

    Parts.Total = Widgets.NewBar(Parts.Header, {})
    Parts.Brief2 = Widgets.Text(Parts.Header, "Body", Small, {
        TextColor3 = Colors.Muted,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    Parts.Now = Widgets.Text(Parts.Header, "Body", Small, {
        TextColor3 = Colors.Muted,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    Parts.Legend = Widgets.Box(Parts.Header, {})
    Widgets.Stack(Parts.Legend, "Horizontal", 18)

    for Order: number, v: string in Theme.Statuses do
        local Item: any = Widgets.Button(View, Parts.Legend, {
            Name = `Legend {v}`,
            LayoutOrder = Order,
            AutomaticSize = Enum.AutomaticSize.X,
            Size = UDim2.fromOffset(0, 22)
        }, function(): ()
            View:SetFilter(View.Filter == v and "All" or v)
        end)

        Widgets.Pad(Item, 21, 0, 0, 0)
        Widgets.DrawIcon(Widgets.NewIcon(Item), v, -21, 4)
        Parts[`Legend{v}`] = Item
    end
end

local function BuildStrip(View: any): ()
    local Parts: any = View.Parts

    Parts.Strip = Widgets.Box(Parts.Root, {
        BackgroundColor3 = Colors.Raise,
        ZIndex = 3,
        Visible = false
    })
    Widgets.Round(Parts.Strip, 6)
    Parts.StripIcon = Widgets.NewIcon(Parts.Strip)
    Parts.StripText = Widgets.Text(Parts.Strip, "Body", Small, {
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    Widgets.Round(Widgets.Button(View, Parts.Strip, {
        Text = "Dismiss",
        BackgroundColor3 = Colors.Border,
        TextXAlignment = Enum.TextXAlignment.Center,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -6, 0.5, 0),
        Size = UDim2.fromOffset(80, 26)
    }, function(): ()
        View.FirstNotice += 1
        View.IsLayoutStale = true
    end), 6)
end

function Header.Build(View: any): ()
    local Parts: any = View.Parts

    Parts.Header = Widgets.Box(Parts.Root, {})
    View:Listen(Parts.Header.InputBegan, function(Input: any): ()
        Frame.Grab(View, Input, "Move")
    end)
    View:Guard("score", BuildScore)
    View:Guard("actions", BuildActions)
    View:Guard("progress bar", BuildProgress)
    View:Guard("notice strip", BuildStrip)
end

local function ArrangeScore(View: any): ()
    local Parts: any, IsWide: boolean = View.Parts, View.Width >= 900
    local IsShown: boolean = View:Shows("List")

    Parts.Header.Visible = IsShown or View.IsMinimized
    Parts.Actions.Visible = IsShown
    Parts.Scores.Visible = IsShown and not View.IsCompact
    Parts.ActionStack.HorizontalAlignment = Enum.HorizontalAlignment[View.IsNarrow and "Left" or "Right"]

    if not View.IsCompact then
        View.Top = 144
        Widgets.Place(Parts.Scores, 20, 40, View.Width - 330, 48)
        Widgets.Place(Parts.Actions, View.Width - 330, 49, 310, 30)
        Parts.ScoreNote.Visible = IsWide

        for Order: number, v: any in Parts.Values do
            v.Caption.Visible = Order < 5 or IsWide
            v.Caption.Size = UDim2.fromOffset((IsWide and 78 or 62) + (Order == 4 and 14 or 0), 40)
        end
    elseif View.IsNarrow then
        View.Top = 146
        Widgets.Place(Parts.Actions, 12, 43, View.Width - 24, 30)
    else
        View.Top = 80
        Widgets.Place(Parts.Actions, View.Width - 454, 5, 310, 30)
    end

    Widgets.Place(Parts.Header, 0, 0, View.Width, View.IsMinimized and Frame.MiniHeight or View.Top)
    View.Top = IsShown and View.Top or Frame.MiniHeight
end

local function ArrangeProgress(View: any): ()
    local Parts: any = View.Parts
    local Left: number, Top: number, Width: number = 20, 98, View.Width - 40

    if View.IsMinimized then
        Left, Top, Width = 14, Frame.BarHeight - 2, math.min(View.Width, Frame.MiniWidth) - 28
    elseif View.IsCompact then
        Left, Top, Width = 12, View.IsNarrow and 82 or 42, View.Width - 24
    end

    View.TotalWidth, View.TotalHeight = Width, View.IsMinimized and 3 or 10
    Widgets.Place(Parts.Total.Object, Left, Top, Width, View.TotalHeight)
    Widgets.Place(Parts.Brief2, Left, Top + 15, Width, View.IsNarrow and 44 or 22)
    Widgets.Place(Parts.Legend, Left, Top + 14, Width, 22)
    Widgets.Place(Parts.Now, Left + 560, Top + 15, Width - 560, 20)
    Parts.Brief2.Visible = View.IsCompact and not View.IsMinimized
    Parts.Legend.Visible = not View.IsCompact and not View.IsMinimized
    Parts.Now.Visible = Parts.Legend.Visible
end

local function ArrangeStrip(View: any): ()
    local Parts: any = View.Parts
    local Total: number, First: number = #View.Notices, View.FirstNotice
    local IsShown: boolean = First <= Total and not View.IsMinimized

    Parts.Strip.Visible = IsShown

    if not IsShown then
        return
    end

    local Prefix: string = Total == 1 and "" or `{First} of {Total}: `
    local Text: string = `{Prefix}{Widgets.Line(View.Notices[First])}`
    local Lines: number = math.clamp(math.ceil(Widgets.Measure(Text) * 1.1 / (View.Width - 164)), 1, 6)
    local Height: number = Lines * Small + 21

    Parts.StripText.Text = Text
    Widgets.Place(Parts.Strip, 12, View.Top, View.Width - 24, Height)
    Widgets.Place(Parts.StripText, 38, 0, View.Width - 164, Height)
    Widgets.DrawIcon(Parts.StripIcon, "Notice", 14, math.floor(Height / 2) - 7)
    View.Top += Height + 8
end

function Header.Arrange(View: any): ()
    View:Guard("score", ArrangeScore)
    View:Guard("progress bar", ArrangeProgress)
    View:Guard("notice strip", ArrangeStrip)
end

local function ReadValues(View: any): {{string}}
    local Summary: any, List: {{string}} = View.Summary, {}

    if not View:IsReady() then
        return {
            {"Done", `{View.Done}/{View.Total}`},
            {"Time", string.format("%.1f s", os.clock() - View.Started)}
        }
    end

    for _, v: string in {"Standard", "Extended", "Security"} do
        table.insert(List, {v, Summary[`Has{v}`] and `{Summary[`{v}Score`]}%` or "-"})
    end

    table.insert(List, {"Checks", `{Summary.ChecksPassed}/{Summary.ChecksRun}`})
    table.insert(List, {"Time", string.format("%.1f s", Summary.Seconds)})

    return List
end

local function PaintScore(View: any): ()
    local Parts: any, List: {{string}} = View.Parts, ReadValues(View)
    local IsReady: boolean, Texts: {string} = View:IsReady(), {}
    local Score: string = `{math.floor(View.Done / math.max(View.Total, 1) * 100)}%`

    if IsReady then
        Score = View.Summary.HasScore == false and "-" or `{View.Summary.Score}%`
    end

    Parts.Score.Text, Parts.Brief.Text = Score, Score
    Parts.ScoreNote.Text = IsReady and "score" or "tested"

    for Order: number, v: any in Parts.Values do
        local Pair: {string} = List[Order] or {"", ""}

        v.Caption.Text, v.Value.Text = Pair[1], Pair[2]

        if List[Order] then
            table.insert(Texts, `{Pair[1]} {Pair[2]}`)
        end
    end

    if not IsReady then
        table.insert(Texts, Widgets.Line(View:DescribeTest() or ""))
    end

    Parts.Brief2.Text = table.concat(Texts, "    ")

    for _, v: string in {"RunFailed", "RunAll", "RunOne"} do
        if Parts[v] then
            Parts[v].TextTransparency = View.IsRunning and 0.55 or 0
        end
    end
end

local function PaintProgress(View: any): ()
    local Parts: any = View.Parts

    if not View:IsReady() then
        Widgets.FillBar(Parts.Total, View.TotalWidth, View.TotalHeight, View.Total, {{Colors.Accent, View.Done}})

        local Name: string?, Check: string? = View:DescribeTest()

        Parts.Now.Text = Name and `{Widgets.Line(Name)}: {Widgets.Line(Check)}` or ""
        return
    end

    Widgets.FillBar(Parts.Total, View.TotalWidth, View.TotalHeight, #View.Settings.Records, Widgets.StatusParts(View.Catalog.Counts, function(Status: string): boolean
        return View:IsLit(Status)
    end))
    Parts.Now.Text = View.SavedPath and `Saved in workspace/{Widgets.Line(View.SavedPath)}` or ""

    if View.Width < 900 then
        Parts.Now.Text = string.format("%.1f s", View.Summary.Seconds)
    end
end

local function PaintLegend(View: any): ()
    for _, v: string in Theme.Statuses do
        local Item: any, Count: number = View.Parts[`Legend{v}`], View.Catalog.Counts[v] or 0

        Item.Text = `{Count} {string.lower(v)}`
        Item.TextColor3 = View:IsLit(v) and Count > 0 and Colors.Text or Colors.Muted
    end
end

function Header.Paint(View: any): ()
    View:Guard("score", PaintScore)
    View:Guard("progress bar", PaintProgress)
    View:Guard("legend", PaintLegend)
end

return Header