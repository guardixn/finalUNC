local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Theme = require("@finalUNC/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

type Tab = {
    Filter: WindowTypes.Filter,
    Statuses: { Types.Status },
}

local TabBar = {}

local Colors = Theme.Colors
local Small: number = Theme.Small

local Tabs: { Tab } = {
    { Filter = "All", Statuses = {} },
    { Filter = "Failed", Statuses = { "Broken", "Partial" } },
    { Filter = "Missing", Statuses = { "Missing" } },
    { Filter = "Skipped", Statuses = { "Skipped" } },
    { Filter = "Working", Statuses = { "Working" } },
}

function TabBar.Build(View: View): ()
    local Holder: Frame = Objects.Box(View.Root, {})
    local Built = {
        Object = Holder,
        Items = {},
    }

    for Order: number, v: Tab in Tabs do
        local Object: TextButton = Buttons.New(View, Holder, {
            Name = `Tab {v.Filter}`,
            BackgroundColor3 = Colors.Base,
            Position = UDim2.new((Order - 1) / #Tabs, 1, 0, 0),
            Size = UDim2.new(1 / #Tabs, -2, 1, 0),
        }, function(): ()
            View:SetFilter(v.Filter)
        end)

        Layout.Round(Object, 6)
        Built.Items[v.Filter] = {
            Object = Object,
            Count = Objects.Text(Object, "Strong", Theme.Body, {
                TextXAlignment = Enum.TextXAlignment.Center,
                Position = UDim2.new(0, 0, 0.5, -19),
                Size = UDim2.new(1, 0, 0, 20),
            }),
            Name = Objects.Text(Object, "Body", Small, {
                Text = v.Filter,
                TextXAlignment = Enum.TextXAlignment.Center,
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.new(1, 0, 0, 18),
            }),
        }
    end

    View.Parts.Tabs = Built
end

function TabBar.Paint(View: View): ()
    local Counts: Types.Counts, Built = View.Catalog.Counts, View.Parts.Tabs

    if not Built then
        return
    end

    for _, v: Tab in Tabs do
        local Count: number = v.Filter == "All" and #View.Settings.Records or 0
        local IsOn: boolean, Item = View.Filter == v.Filter, Built.Items[v.Filter]

        for _, Status: Types.Status in v.Statuses do
            Count += Counts[Status] or 0
            IsOn = IsOn or View.Filter == Status
        end

        Item.Count.Text = tostring(Count)
        Item.Count.TextColor3 = (IsOn or Count > 0) and Colors.Text or Colors.Muted
        Item.Name.TextColor3 = IsOn and Colors.Text or Colors.Muted
        Item.Object.BackgroundColor3 = IsOn and Colors.Raise or Colors.Base
    end
end

return TabBar
