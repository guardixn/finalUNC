local Theme: {[string]: any} = Import("Core/Window/Theme")
local Widgets: {[string]: any} = Import("Core/Window/Widgets")
local Overview: {[string]: any} = Import("Core/Window/Overview")
local Details: {[string]: any} = Import("Core/Window/Details")
local Guide: {[string]: any} = Import("Core/Window/Guide")

local Panel: {[string]: any} = {}

local Colors: {[string]: Color3} = Theme.Colors
local ToolsHeight: number = 46
local ProofWidth: number = 680

local function NewSide(Tools: any, Side: string): any
    local Object: any = Widgets.Box(Tools, {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -24, 1, 0)
    })

    Widgets.Stack(Object, "Horizontal", 6, Side)

    return Object
end

local function BuildTools(View: any): ()
    local Parts: any = View.Parts
    local Tools: any = Widgets.Box(Parts.Panel, {
        Size = UDim2.new(1, 0, 0, ToolsHeight)
    })
    local Left: any, Right: any = NewSide(Tools, "Left"), NewSide(Tools, "Right")

    Widgets.Box(Tools, {
        BackgroundColor3 = Colors.Border,
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1)
    })
    Parts.Back = Widgets.Action(View, Left, 1, "Back", false, function(): ()
        View:ShowList()
    end)
    Parts.ToOverview = Widgets.Action(View, Left, 2, "Overview", false, function(): ()
        View:ShowOverview()
    end)
    Parts.Heading = Widgets.Text(Left, "Strong", Theme.Body, {
        Text = "Overview",
        LayoutOrder = 3,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 24)
    })
    Widgets.Pad(Parts.Heading, 4, 0, 0, 0)
    Parts.Previous = Widgets.Action(View, Left, 4, "<", false, function(): ()
        View:Jump(-1)
    end)
    Parts.Next = Widgets.Action(View, Left, 5, ">", false, function(): ()
        View:Jump(1)
    end)
    Parts.Where = Widgets.Text(Left, "Body", Theme.Small, {
        LayoutOrder = 6,
        TextColor3 = Colors.Muted,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 24)
    })
    Widgets.Pad(Parts.Where, 4, 0, 0, 0)
    Parts.CopyOne = Widgets.Action(View, Right, 1, "Copy", false, function(): ()
        View:CopySelected()
    end)
    Parts.RunOne = Widgets.Action(View, Right, 2, "Run again", false, function(): ()
        View:Rerun({View.Selected})
    end)
    Parts.ToFailure = Widgets.Action(View, Right, 3, "Go to first failure", true, function(): ()
        View:ShowFirstFailure()
    end)
end

function Panel.Build(View: any): ()
    local Object: any = Widgets.Box(View.Parts.Root, {
        BackgroundColor3 = Colors.Panel,
        ClipsDescendants = true
    })

    Widgets.Round(Object, 6)
    View.Parts.Panel = Object
    View:Guard("details bar", BuildTools)
    View:Guard("overview", Overview.Build)
    View:Guard("details", Details.Build)
    View:Guard("guide", Guide.Build)
end

function Panel.Arrange(View: any): ()
    local Parts: any = View.Parts
    local Left: number = View.IsCompact and 8 or View.Side
    local Width: number, Height: number = View.Width - Left - 8, View.Height - View.Top - 8

    View.PanelWidth, View.PanelHeight = Width, Height - ToolsHeight
    Parts.Panel.Visible = View:Shows("Panel")
    Widgets.Place(Parts.Panel, Left, View.Top, Width, Height)

    for _, v: string in {"Overview", "Details", "Guide"} do
        if Parts[v] then
            Widgets.Place(Parts[v], 0, ToolsHeight, Width - 3, Height - ToolsHeight - 3)
        end
    end
end

local function DescribePlace(View: any): string
    local List: {any}, Position: number? = View.Catalog:Failures(View.Selected)
    local Count: number = #List
    local Failures: string = `{Count} {Count == 1 and "failure" or "failures"}`

    if View.Mode == "Details" and Position then
        return View.PanelWidth < 480 and `{Position} of {Count}` or `Failure {Position} of {Count}`
    end

    if View.Mode == "Overview" and not View:IsReady() then
        return `{View.Done} of {View.Total} functions tested`
    end

    local Text: string = View.Mode == "Overview" and Count == 0 and "no function failed" or Failures
    local Unproven: number = View:IsReady() and View.Summary.Unproven or 0

    if View.Mode ~= "Overview" or Unproven == 0 or View.PanelWidth < ProofWidth then
        return Text
    end

    return `{Text}, {Unproven} {Unproven == 1 and "needs" or "need"} the lobby for the full proof`
end

function Panel.PaintTools(View: any): ()
    local Parts: any = View.Parts
    local IsDetails: boolean, IsOverview: boolean = View.Mode == "Details", View.Mode == "Overview"
    local HasFailures: boolean = View.Catalog:FirstFailure() ~= nil

    Parts.Back.Visible = View.IsCompact
    Parts.ToOverview.Visible = not IsOverview and not View.IsCompact
    Parts.Heading.Visible = IsOverview
    Parts.Previous.Visible, Parts.Next.Visible = IsDetails, IsDetails
    Parts.CopyOne.Visible, Parts.RunOne.Visible = IsDetails, IsDetails
    Parts.ToFailure.Visible = IsOverview and HasFailures and View:IsReady()
    Parts.ToFailure.Text = View.PanelWidth < 480 and "First failure" or "Go to first failure"
    Parts.RunOne.Text = View.PanelWidth < 480 and "Run" or "Run again"
    Parts.Where.Visible = View.Mode ~= "Guide"
    Parts.Where.Text = DescribePlace(View)

    for _, v: string in {"Previous", "Next"} do
        Parts[v].TextTransparency = HasFailures and 0 or 0.55
    end
end

function Panel.Paint(View: any): ()
    local Parts: any = View.Parts

    for _, v: string in {"Overview", "Details", "Guide"} do
        if Parts[v] then
            Parts[v].Visible = View.Mode == v
        end
    end

    View:Guard("details bar", Panel.PaintTools)

    if View.Mode == "Details" then
        View:Guard("details", Details.Paint)
    elseif View.Mode == "Guide" then
        View:Guard("guide", Guide.Paint)
    end
end

return Panel