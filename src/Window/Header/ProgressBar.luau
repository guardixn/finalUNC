local Bars = require("@finalUNC/Window/Widgets/Bars")
local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Icons = require("@finalUNC/Window/Widgets/Icons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Placement = require("@finalUNC/Window/Frame/Placement")
local Strings = require("@finalUNC/Window/Widgets/Strings")
local Theme = require("@finalUNC/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local ProgressBar = {}

local Colors = Theme.Colors
local Small: number = Theme.Small

function ProgressBar.Build(View: View, Parent: Frame): ()
    local Total: WindowTypes.Bar = Bars.New(Parent, {})
    local Brief: TextLabel = Objects.Text(Parent, "Body", Small, {
        TextColor3 = Colors.Muted,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local Now: TextLabel = Objects.Text(Parent, "Body", Small, {
        TextColor3 = Colors.Muted,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
    local Legend: Frame = Objects.Box(Parent, {})
    local Items: { [Types.Status]: TextButton } = {}

    Layout.StackAcross(Legend, 18)

    local function AddItem(Order: number, Status: Types.Status, Filter: WindowTypes.Filter): ()
        local Item: TextButton = Buttons.New(View, Legend, {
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

        Layout.Pad(Item, 21, 0, 0, 0)
        Icons.Draw(Icons.New(Item), Status, -21, 4)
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

function ProgressBar.Arrange(View: View): ()
    local Progress = View.Parts.Progress
    local Left: number, Top: number, Width: number = 20, 98, View.Width - 40

    if View.IsMinimized then
        Left, Top, Width = 14, Placement.BarHeight - 2, math.min(View.Width, Placement.MiniWidth) - 28
    elseif View.IsCompact then
        Left, Top, Width = 12, View.IsNarrow and 82 or 42, View.Width - 24
    end

    View.TotalWidth, View.TotalHeight = Width, View.IsMinimized and 3 or 10

    if not Progress then
        return
    end

    Layout.Place(Progress.Total.Object, Left, Top, Width, View.TotalHeight)
    Layout.Place(Progress.Brief, Left, Top + 15, Width, View.IsNarrow and 44 or 22)
    Layout.Place(Progress.Legend, Left, Top + 14, Width, 22)
    Layout.Place(Progress.Now, Left + 560, Top + 15, Width - 560, 20)
    Progress.Brief.Visible = View.IsCompact and not View.IsMinimized
    Progress.Legend.Visible = not View.IsCompact and not View.IsMinimized
    Progress.Now.Visible = Progress.Legend.Visible
end

function ProgressBar.Paint(View: View): ()
    local Move: WindowTypes.Move? = nil
    local Progress, Summary: Types.Summary? = View.Parts.Progress, View.Summary

    if not Progress then
        return
    end

    if not View.Held and not View.IsMinimized then
        Move = function(Object: GuiObject, Goal: WindowTypes.Properties): ()
            View:Animate(Object, 0.3, Goal)
        end
    end

    if not Summary or not View:IsReady() then
        local Name: string?, Check: string? = View:DescribeTest()

        Bars.Fill(Progress.Total, View.TotalWidth, View.TotalHeight, View.Total, {
            {
                Color = Colors.Accent,
                Count = View.Done,
            },
        }, Move)
        Progress.Now.Text = Name and `{Strings.Line(Name)}: {Strings.Line(Check)}` or ""
        return
    end

    local Shares: { WindowTypes.Share } = Bars.SharesOf(View.Catalog.Counts, function(Status: Types.Status): boolean
        return View:IsLit(Status)
    end)

    Bars.Fill(Progress.Total, View.TotalWidth, View.TotalHeight, #View.Settings.Records, Shares, Move)
    Progress.Now.Text = View.SavedPath and `Saved in workspace/{Strings.Line(View.SavedPath)}` or ""

    if View.Width < 900 then
        Progress.Now.Text = string.format("%.1f s", Summary.Seconds)
    end
end

function ProgressBar.PaintLegend(View: View): ()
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

return ProgressBar
