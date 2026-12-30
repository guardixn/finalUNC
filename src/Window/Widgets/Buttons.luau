local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Theme = require("@finalUNC/Window/Theme")
local WindowTypes = require("@finalUNC/Window/Types")

type Properties = WindowTypes.Properties
type View = WindowTypes.View

local Buttons = {}

local Colors = Theme.Colors

function Buttons.New(View: View, Parent: Instance, Properties: Properties, Action: () -> ()): TextButton
    Properties.AutoButtonColor = false
    Properties.SelectionImageObject = View.Halo

    local Object: TextButton = Objects.Write(Instance.new("TextButton"), Parent, "Medium", Theme.Small, Properties)

    View:Listen(Object.Activated, function(): ()
        Action()
    end)

    return Object
end

function Buttons.Hover(View: View, Object: GuiObject, Rest: Color3, Over: Color3): ()
    View:Listen(Object.MouseEnter, function(): ()
        View:Animate(Object, 0.1, {
            BackgroundColor3 = Over,
        })
    end)
    View:Listen(Object.MouseLeave, function(): ()
        View:Animate(Object, 0.1, {
            BackgroundColor3 = Rest,
        })
    end)
end

function Buttons.Action(
    View: View,
    Parent: Instance,
    Order: number,
    Text: string,
    IsPrimary: boolean,
    Action: () -> ()
): TextButton
    local Rest: Color3 = IsPrimary and Colors.Accent or Colors.Raise
    local Object: TextButton = Buttons.New(View, Parent, {
        Text = Text,
        LayoutOrder = Order,
        BackgroundColor3 = Rest,
        TextXAlignment = Enum.TextXAlignment.Center,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 30),
    }, Action)

    Layout.Round(Object, 6)
    Layout.Pad(Object, 12, 12, 0, 0)
    Buttons.Hover(View, Object, Rest, IsPrimary and Colors.AccentOver or Colors.Border)

    return Object
end

return Buttons
