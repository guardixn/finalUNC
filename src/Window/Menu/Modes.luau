local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Theme = require("@finalUNC/Window/Theme")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local Modes = {
    Height = 78,
}

local Colors = Theme.Colors

function Modes.Paint(View: View, Built: WindowTypes.Modes): ()
    local Chosen: TextButton = View.IsLenient and Built.Lenient or Built.Strict

    for _, v: TextButton in { Built.Strict, Built.Lenient } do
        v.BackgroundColor3 = v == Chosen and Colors.Accent or Colors.Border
        v.TextColor3 = v == Chosen and Colors.Text or Colors.Muted
    end

    Built.Text.Text = View.IsLenient and "Only asks if a function works." or "Every edge case counts."
end

function Modes.New(View: View, Parent: Frame, Edge: number): WindowTypes.Modes
    local New: WindowTypes.Modes? = nil

    local function Add(Name: string, Left: number, IsLenient: boolean): TextButton
        local Object: TextButton = Buttons.New(View, Parent, {
            Name = Name,
            Text = Name,
            BackgroundColor3 = Colors.Border,
            TextXAlignment = Enum.TextXAlignment.Center,
            Position = UDim2.new(Left, Edge + 4, 0, Edge + 4),
            Size = UDim2.new(0.5, -Edge * 2 - 4, 0, 30),
        }, function(): ()
            View.IsLenient = IsLenient

            if New then
                Modes.Paint(View, New)
            end
        end)

        Layout.Round(Object, 6)

        return Object
    end

    local Built: WindowTypes.Modes = {
        Strict = Add("Strict", 0, false),
        Lenient = Add("Lenient", 0.5, true),
        Text = Objects.Text(Parent, "Body", Theme.Small, {
            TextColor3 = Colors.Muted,
            Position = UDim2.fromOffset(Edge + 10, 46),
            Size = UDim2.new(1, -Edge * 2 - 20, 0, 22),
        }),
    }

    New = Built
    Modes.Paint(View, Built)

    return Built
end

return Modes
