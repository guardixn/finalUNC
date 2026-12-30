local ActionBar = require("@finalUNC/Window/Header/ActionBar")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local NoticeStrip = require("@finalUNC/Window/Header/NoticeStrip")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Placement = require("@finalUNC/Window/Frame/Placement")
local Pointer = require("@finalUNC/Window/Frame/Pointer")
local ProgressBar = require("@finalUNC/Window/Header/ProgressBar")
local ScoreBoard = require("@finalUNC/Window/Header/ScoreBoard")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local Header = {}

function Header.Build(View: View): ()
    local Object: Frame = Objects.Box(View.Root, {})

    View.Parts.Header = Object
    View:Listen(Object.InputBegan, function(Input: InputObject): ()
        Pointer.Grab(View, Input, "Move")
    end)
    View:Guard("score", ScoreBoard.Build, Object)
    View:Guard("actions", ActionBar.Build, Object)
    View:Guard("progress bar", ProgressBar.Build, Object)
    View:Guard("notice strip", NoticeStrip.Build)
end

local function TopOf(View: View, IsShown: boolean): number
    if not IsShown then
        return Placement.MiniHeight
    elseif View.IsNarrow then
        return 146
    end

    return View.IsCompact and 80 or 144
end

function Header.Arrange(View: View): ()
    local Object: Frame?, IsShown: boolean = View.Parts.Header, View:Shows("List")

    View.Top = TopOf(View, IsShown)

    if Object then
        Object.Visible = IsShown or View.IsMinimized
        Layout.Place(Object, 0, 0, View.Width, View.Top)
    end

    View:Guard("score", ScoreBoard.Arrange)
    View:Guard("actions", ActionBar.Arrange)
    View:Guard("progress bar", ProgressBar.Arrange)
    View:Guard("notice strip", NoticeStrip.Arrange)
end

function Header.Paint(View: View): ()
    View:Guard("score", ScoreBoard.Paint)
    View:Guard("actions", ActionBar.Paint)
    View:Guard("progress bar", ProgressBar.Paint)
    View:Guard("legend", ProgressBar.PaintLegend)
end

return Header
