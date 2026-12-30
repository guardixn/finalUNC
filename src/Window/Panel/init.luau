local Details = require("@finalUNC/Window/Panel/Details")
local Guide = require("@finalUNC/Window/Panel/Guide")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Overview = require("@finalUNC/Window/Panel/Overview")
local Theme = require("@finalUNC/Window/Theme")
local Toolbar = require("@finalUNC/Window/Panel/Toolbar")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local Panel = {}

local Colors = Theme.Colors

function Panel.Build(View: View): ()
    local Object: Frame = Objects.Box(View.Root, {
        BackgroundColor3 = Colors.Panel,
        ClipsDescendants = true,
    })

    Layout.Round(Object, 6)
    View.Parts.Panel = Object
    View:Guard("details bar", Toolbar.Build, Object)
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

    View.PanelWidth, View.PanelHeight = Width, Height - Toolbar.Height

    if Object then
        Object.Visible = View:Shows("Panel")
        Layout.Place(Object, Left, View.Top, Width, Height)
    end

    for _, v: WindowTypes.Mode in Modes do
        local Page: ScrollingFrame? = PageOf(View, v)

        if Page then
            Layout.Place(Page, 0, Toolbar.Height, Width - 3, Height - Toolbar.Height - 3)
        end
    end
end

function Panel.Paint(View: View): ()
    for _, v: WindowTypes.Mode in Modes do
        local Page: ScrollingFrame? = PageOf(View, v)

        if Page then
            Page.Visible = View.Mode == v
        end

        if Page and Page.Visible and View.WantsSlide then
            Page.Position = UDim2.fromOffset(12, Toolbar.Height)
            View:Animate(Page, 0.16, {
                Position = UDim2.fromOffset(0, Toolbar.Height),
            })
        end
    end

    View.WantsSlide = false
    View:Guard("details bar", Toolbar.Paint)

    if View.Mode == "Details" then
        View:Guard("details", Details.Paint)
    elseif View.Mode == "Guide" then
        View:Guard("guide", Guide.Paint)
    end
end

return Panel
