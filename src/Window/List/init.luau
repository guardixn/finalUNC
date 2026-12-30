local Layout = require("@finalUNC/Window/Widgets/Layout")
local RowList = require("@finalUNC/Window/List/RowList")
local SearchBox = require("@finalUNC/Window/List/SearchBox")
local TabBar = require("@finalUNC/Window/List/TabBar")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local List = {}

function List.Build(View: View): ()
    View:Guard("search", SearchBox.Build)
    View:Guard("tabs", TabBar.Build)
    View:Guard("function list", RowList.Build)
end

function List.Arrange(View: View): ()
    local Parts: WindowTypes.Parts, IsShown: boolean = View.Parts, View:Shows("List")
    local Side: number = View.IsCompact and View.Width or math.clamp(math.floor(View.Width * 0.265), 344, 420)
    local IsShort: boolean, Half: number = View.IsCompact and not View.IsNarrow, math.floor(Side * 0.36)
    local Top: number = View.Top + (IsShort and 46 or View.IsTouch and 94 or 90)

    View.Side, View.RowHeight = Side, View.IsTouch and 40 or 32
    View.ListWidth, View.ListHeight = Side - 24, View.Height - Top - 8

    if Parts.Search then
        Parts.Search.Visible = IsShown
        Layout.Place(Parts.Search, 12, View.Top, IsShort and Half or Side - 24, (IsShort or View.IsTouch) and 38 or 34)
    end

    if Parts.Tabs then
        Parts.Tabs.Object.Visible = IsShown

        if IsShort then
            Layout.Place(Parts.Tabs.Object, 20 + Half, View.Top - 2, Side - Half - 32, 42)
        else
            Layout.Place(Parts.Tabs.Object, 12, View.Top + (View.IsTouch and 44 or 40), Side - 24, 44)
        end
    end

    if not Parts.List then
        return
    end

    Layout.Place(Parts.List.Object, 12, Top, Side - 14, View.ListHeight)
    Layout.Place(Parts.List.Empty, 12, Top, Side - 24, View.ListHeight)

    if not IsShown then
        Parts.List.Object.Visible, Parts.List.Empty.Visible = false, false
    end

    for _ = #Parts.List.Rows + 1, math.ceil(View.ListHeight / View.RowHeight) + 1 do
        table.insert(Parts.List.Rows, RowList.NewRow(View, Parts.List.Object))
    end
end

return List
