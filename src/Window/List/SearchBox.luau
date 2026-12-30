local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Theme = require("@finalUNC/Window/Theme")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local SearchBox = {}

local Colors = Theme.Colors
local Small: number = Theme.Small

function SearchBox.Build(View: View): ()
    local Search: TextBox = Objects.Write(Instance.new("TextBox"), View.Root, "Body", Small, {
        BackgroundColor3 = Colors.Raise,
        PlaceholderText = "Search functions",
        PlaceholderColor3 = Colors.Muted,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
        SelectionImageObject = View.Halo,
    })
    local Ring: UIStroke = Layout.Outline(Search, Colors.Accent, 1.5)

    View.Parts.Search, Ring.Enabled = Search, false
    Layout.Round(Search, 6)
    Layout.Pad(Search, 12, 12, 0, 0)
    View:Listen(Search.Focused, function(): ()
        Ring.Enabled = true
    end)
    View:Listen(Search.FocusLost, function(): ()
        Ring.Enabled = false
    end)
    View:Listen(Search:GetPropertyChangedSignal("Text"), function(): ()
        View:SetQuery(Search.Text)
    end)
end

return SearchBox
