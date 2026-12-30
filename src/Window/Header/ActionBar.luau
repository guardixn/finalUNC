local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Icons = require("@finalUNC/Window/Widgets/Icons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Menu = require("@finalUNC/Window/Menu")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local ActionBar = {}

function ActionBar.Build(View: View, Parent: Frame): ()
    local Object: Frame = Objects.Box(Parent, {
        ZIndex = 4,
    })
    local Stack: UIListLayout = Layout.StackAcross(Object, 8, Enum.HorizontalAlignment.Right)

    local Run: TextButton = Buttons.Action(View, Object, 3, "Run tests", false, function(): ()
        if View.IsRunning then
            View:Say("Wait until the current run ends")
        else
            Menu.Toggle(View, "Run")
        end
    end)
    local Share: TextButton = Buttons.Action(View, Object, 2, "Share", false, function(): ()
        Menu.Toggle(View, "Share")
    end)

    for _, v: TextButton in Icons.Exist() and { Run, Share } or {} do
        Layout.SetPad(v, 12, 28)
        Objects.Text(v, "Icon", 18, {
            Text = "chevron-small-down",
            Position = UDim2.new(1, 4, 0, 0),
            Size = UDim2.new(0, 16, 1, 0),
        })
    end

    View.Parts.Actions = {
        Object = Object,
        Stack = Stack,
        CopyFix = Buttons.Action(View, Object, 1, "Copy for AI", true, function(): ()
            View:CopyFix()
        end),
        Share = Share,
        Run = Run,
    }
end

function ActionBar.Arrange(View: View): ()
    local Actions = View.Parts.Actions

    if not Actions then
        return
    end

    Actions.Object.Visible = View:Shows("List")
    Actions.Stack.HorizontalAlignment = View.IsNarrow and Enum.HorizontalAlignment.Left
        or Enum.HorizontalAlignment.Right

    if View.IsNarrow then
        Layout.Place(Actions.Object, 12, 43, View.Width - 24, 30)
    elseif View.IsCompact then
        Layout.Place(Actions.Object, View.Width - 474, 5, 330, 30)
    else
        Layout.Place(Actions.Object, View.Width - 360, 49, 340, 30)
    end
end

function ActionBar.Paint(View: View): ()
    local Actions, Tools = View.Parts.Actions, View.Parts.Tools
    local Transparency: number = View.IsRunning and 0.55 or 0

    if Actions then
        Actions.Run.TextTransparency = Transparency
        Actions.CopyFix.Visible = View:IsReady()
    end

    if Tools then
        Tools.RunOne.TextTransparency = Transparency
    end
end

return ActionBar
