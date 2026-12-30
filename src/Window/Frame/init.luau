local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Placement = require("@finalUNC/Window/Frame/Placement")
local Pointer = require("@finalUNC/Window/Frame/Pointer")
local Theme = require("@finalUNC/Window/Theme")
local TitleBar = require("@finalUNC/Window/Frame/TitleBar")
local Toast = require("@finalUNC/Window/Frame/Toast")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local Frame = {}

local Colors = Theme.Colors

function Frame.NewRoot(): (ScreenGui, Frame, Frame)
    local Gui: ScreenGui = Objects.Make(Instance.new("ScreenGui"), nil, {
        Name = Theme.Title,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        AutoLocalize = false,
        DisplayOrder = 1000000,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    local Root: Frame = Objects.Box(Gui, {
        BackgroundColor3 = Colors.Base,
        Active = true,
        ClipsDescendants = true,
    })
    local Halo: Frame = Objects.Box(nil, {
        Size = UDim2.fromScale(1, 1),
    })

    Layout.Round(Root, 8)
    Layout.Outline(Root, Colors.Border, 1)
    Layout.Round(Halo, 6)
    Layout.Outline(Halo, Colors.Accent, 2)

    return Gui, Root, Halo
end

function Frame.Build(View: View): ()
    View:Listen(View.Gui.Destroying, function(): ()
        View:Destroy()
    end)
    View:Guard("title bar", TitleBar.Build)
    View:Guard("messages", Toast.Build)
    View:Guard("resize grip", Pointer.BuildGrip)
    View:Guard("input", Pointer.BuildInput)
end

function Frame.Arrange(View: View): ()
    local Bar, Grip: TextButton? = View.Parts.Bar, View.Parts.Grip
    local Width: number = View.IsMinimized and math.min(View.Width, Placement.MiniWidth) or View.Width
    local HasActions: boolean = View.IsCompact and not View.IsNarrow and not View.IsMinimized
    local HasDiscord: boolean = not View.IsCompact and not View.IsMinimized
    local Reserved: number = HasActions and 454 or HasDiscord and 234 or 164

    Placement.Anchor(View)

    if Grip then
        Grip.Visible = not View.IsMinimized
    end

    if not Bar then
        return
    end

    Layout.Place(Bar.Object, 0, 0, Width, Placement.BarHeight)
    Layout.Place(Bar.Brand, View.IsCompact and 14 or 20, 0, Width - Reserved, Placement.BarHeight)
    Bar.About.Visible = HasDiscord
    Bar.Discord.Visible = HasDiscord
    Bar.Brief.Visible = View.IsCompact or View.IsMinimized
    Bar.Grid.Visible = View.IsCompact and not View.IsMinimized
    Bar.Help.Visible = not View.IsMinimized

    if Bar.MinimizeStroke then
        Bar.MinimizeStroke.Visible = View.IsMinimized
    else
        Bar.Minimize.Text = View.IsMinimized and "plus-small" or "minus"
    end
end

return Frame
