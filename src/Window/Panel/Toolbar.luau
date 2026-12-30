local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Icons = require("@finalUNC/Window/Widgets/Icons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Theme = require("@finalUNC/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local Toolbar = {
    Height = 46,
}

local Colors = Theme.Colors
local ProofWidth: number = 680
local SmallWidth: number = 480

local function NewSide(Tools: Frame, Side: Enum.HorizontalAlignment): Frame
    local Object: Frame = Objects.Box(Tools, {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -24, 1, 0),
    })

    Layout.StackAcross(Object, 6, Side)

    return Object
end

function Toolbar.Build(View: View, Parent: Frame): ()
    local Object: Frame = Objects.Box(Parent, {
        Size = UDim2.new(1, 0, 0, Toolbar.Height),
    })
    local Left: Frame = NewSide(Object, Enum.HorizontalAlignment.Left)
    local Right: Frame = NewSide(Object, Enum.HorizontalAlignment.Right)

    Objects.Box(Object, {
        BackgroundColor3 = Colors.Border,
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1),
    })

    local Heading: TextLabel = Objects.Text(Left, "Strong", Theme.Body, {
        Text = "Overview",
        LayoutOrder = 3,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 24),
    })
    local Where: TextLabel = Objects.Text(Left, "Body", Theme.Small, {
        LayoutOrder = 6,
        TextColor3 = Colors.Muted,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 24),
    })

    Layout.Pad(Heading, 4, 0, 0, 0)
    Layout.Pad(Where, 4, 0, 0, 0)

    local Previous: TextButton = Buttons.Action(View, Left, 4, "<", false, function(): ()
        View:Jump(-1)
    end)
    local Next: TextButton = Buttons.Action(View, Left, 5, ">", false, function(): ()
        View:Jump(1)
    end)

    Previous.Name, Next.Name = "Previous", "Next"
    Icons.Use(Previous, "chevron-small-left", 20)
    Icons.Use(Next, "chevron-small-right", 20)
    View.Parts.Tools = {
        Back = Buttons.Action(View, Left, 1, "Back", false, function(): ()
            View:ShowList()
        end),
        ToOverview = Buttons.Action(View, Left, 2, "Overview", false, function(): ()
            View:ShowOverview()
        end),
        Heading = Heading,
        Previous = Previous,
        Next = Next,
        Where = Where,
        CopyOne = Buttons.Action(View, Right, 1, "Copy result", false, function(): ()
            View:CopySelected()
        end),
        RunOne = Buttons.Action(View, Right, 2, "Run again", false, function(): ()
            if View.Selected then
                View:Rerun({ View.Selected }, "Same")
            end
        end),
        ToFailure = Buttons.Action(View, Right, 3, "Go to first failure", true, function(): ()
            View:ShowFirstFailure()
        end),
    }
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

function Toolbar.Paint(View: View): ()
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

return Toolbar
