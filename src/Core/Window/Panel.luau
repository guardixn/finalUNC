local Details = require("@finalUNC/Core/Window/Details")
local Guide = require("@finalUNC/Core/Window/Guide")
local Overview = require("@finalUNC/Core/Window/Overview")
local Theme = require("@finalUNC/Core/Window/Theme")
local Types = require("@finalUNC/Types")
local Widgets = require("@finalUNC/Core/Window/Widgets")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type View = WindowTypes.View

local Panel = {}

local Colors = Theme.Colors
local ToolsHeight: number = 46
local ProofWidth: number = 680
local SmallWidth: number = 480

local function NewSide(Tools: Frame, Side: Enum.HorizontalAlignment): Frame
    local Object: Frame = Widgets.Box(Tools, {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -24, 1, 0),
    })

    Widgets.StackAcross(Object, 6, Side)

    return Object
end

local function BuildTools(View: View, Parent: Frame): ()
    local Object: Frame = Widgets.Box(Parent, {
        Size = UDim2.new(1, 0, 0, ToolsHeight),
    })
    local Left: Frame = NewSide(Object, Enum.HorizontalAlignment.Left)
    local Right: Frame = NewSide(Object, Enum.HorizontalAlignment.Right)

    Widgets.Box(Object, {
        BackgroundColor3 = Colors.Border,
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1),
    })

    local Heading: TextLabel = Widgets.Text(Left, "Strong", Theme.Body, {
        Text = "Overview",
        LayoutOrder = 3,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 24),
    })
    local Where: TextLabel = Widgets.Text(Left, "Body", Theme.Small, {
        LayoutOrder = 6,
        TextColor3 = Colors.Muted,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 24),
    })

    Widgets.Pad(Heading, 4, 0, 0, 0)
    Widgets.Pad(Where, 4, 0, 0, 0)

    local Previous: TextButton = Widgets.Action(View, Left, 4, "<", false, function(): ()
        View:Jump(-1)
    end)
    local Next: TextButton = Widgets.Action(View, Left, 5, ">", false, function(): ()
        View:Jump(1)
    end)

    Previous.Name, Next.Name = "Previous", "Next"
    Widgets.UseIcon(Previous, "chevron-small-left", 20)
    Widgets.UseIcon(Next, "chevron-small-right", 20)
    View.Parts.Tools = {
        Back = Widgets.Action(View, Left, 1, "Back", false, function(): ()
            View:ShowList()
        end),
        ToOverview = Widgets.Action(View, Left, 2, "Overview", false, function(): ()
            View:ShowOverview()
        end),
        Heading = Heading,
        Previous = Previous,
        Next = Next,
        Where = Where,
        CopyOne = Widgets.Action(View, Right, 1, "Copy result", false, function(): ()
            View:CopySelected()
        end),
        RunOne = Widgets.Action(View, Right, 2, "Run again", false, function(): ()
            if View.Selected then
                View:Rerun({ View.Selected }, "Same")
            end
        end),
        ToFailure = Widgets.Action(View, Right, 3, "Go to first failure", true, function(): ()
            View:ShowFirstFailure()
        end),
    }
end

function Panel.Build(View: View): ()
    local Object: Frame = Widgets.Box(View.Root, {
        BackgroundColor3 = Colors.Panel,
        ClipsDescendants = true,
    })

    Widgets.Round(Object, 6)
    View.Parts.Panel = Object
    View:Guard("details bar", BuildTools, Object)
    View:Guard("overview", Overview.Build, Object)
    View:Guard("details", Details.Build, Object)
    View:Guard("guide", Guide.Build, Object)
end

local function PageOf(View: View, Mode: WindowTypes.Mode): ScrollingFrame?
    local Parts: WindowTypes.Parts = View.Parts

    if Mode == "Overview" then
        return Parts.Overview and Parts.Overview.Object
    elseif Mode == "Details" then
        return Parts.Details and Parts.Details.Object
    end

    return Parts.Guide and Parts.Guide.Object
end

local Modes: { WindowTypes.Mode } = { "Overview", "Details", "Guide" }

function Panel.Arrange(View: View): ()
    local Object: Frame?, Left: number = View.Parts.Panel, View.IsCompact and 8 or View.Side
    local Width: number, Height: number = View.Width - Left - 8, View.Height - View.Top - 8

    View.PanelWidth, View.PanelHeight = Width, Height - ToolsHeight

    if Object then
        Object.Visible = View:Shows("Panel")
        Widgets.Place(Object, Left, View.Top, Width, Height)
    end

    for _, v: WindowTypes.Mode in Modes do
        local Page: ScrollingFrame? = PageOf(View, v)

        if Page then
            Widgets.Place(Page, 0, ToolsHeight, Width - 3, Height - ToolsHeight - 3)
        end
    end
end

local function DescribeNeeds(Count: number, What: string): string
    if Count == 0 then
        return ""
    end

    return `, {Count} {Count == 1 and "needs" or "need"} {What}`
end

local function DescribePlace(View: View): string
    local List: { Types.Record }, Position: number? = View.Catalog:Failures(View.Selected)
    local Count: number, Summary: Types.Summary? = #List, View.Summary
    local Failures: string = `{Count} {Count == 1 and "failure" or "failures"}`

    if View.Mode == "Details" and Position then
        return View.PanelWidth < SmallWidth and `{Position} of {Count}` or `Failure {Position} of {Count}`
    elseif View.Mode ~= "Overview" then
        return Failures
    elseif not Summary or not View:IsReady() then
        return `{View.Done} of {View.Total} functions tested`
    end

    local Text: string = Count == 0 and "no function failed" or Failures

    if View.PanelWidth < ProofWidth then
        return Text
    end

    return Text .. DescribeNeeds(Summary.Unproven, "the lobby") .. DescribeNeeds(Summary.Unanswered, "your help")
end

function Panel.PaintTools(View: View): ()
    local Tools = View.Parts.Tools
    local IsDetails: boolean, IsOverview: boolean = View.Mode == "Details", View.Mode == "Overview"
    local IsSmall: boolean = View.PanelWidth < SmallWidth
    local HasFailures: boolean = View.Catalog:FirstFailure() ~= nil

    if not Tools then
        return
    end

    Tools.Back.Visible = View.IsCompact
    Tools.ToOverview.Visible = not IsOverview and not View.IsCompact
    Tools.Heading.Visible = IsOverview
    Tools.CopyOne.Visible, Tools.RunOne.Visible = IsDetails, IsDetails
    Tools.ToFailure.Visible = IsOverview and HasFailures and View:IsReady()
    Tools.ToFailure.Text = IsSmall and "First failure" or "Go to first failure"
    Tools.RunOne.Text = IsSmall and "Run" or "Run again"
    Tools.CopyOne.Text = IsSmall and "Copy" or "Copy result"
    Tools.Where.Visible = View.Mode ~= "Guide"
    Tools.Where.Text = DescribePlace(View)

    for _, v: TextButton in { Tools.Previous, Tools.Next } do
        v.Visible = IsDetails
        v.TextTransparency = HasFailures and 0 or 0.55
    end
end

function Panel.Paint(View: View): ()
    for _, v: WindowTypes.Mode in Modes do
        local Page: ScrollingFrame? = PageOf(View, v)

        if Page then
            Page.Visible = View.Mode == v
        end

        if Page and Page.Visible and View.WantsSlide then
            Page.Position = UDim2.fromOffset(12, ToolsHeight)
            View:Animate(Page, 0.16, {
                Position = UDim2.fromOffset(0, ToolsHeight),
            })
        end
    end

    View.WantsSlide = false
    View:Guard("details bar", Panel.PaintTools)

    if View.Mode == "Details" then
        View:Guard("details", Details.Paint)
    elseif View.Mode == "Guide" then
        View:Guard("guide", Guide.Paint)
    end
end

return Panel
