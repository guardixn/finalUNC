local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Strings = require("@finalUNC/Window/Widgets/Strings")
local Theme = require("@finalUNC/Window/Theme")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local Toast = {}

local Colors = Theme.Colors
local ToastSeconds: number = 3

function Toast.Build(View: View): ()
    local Toast: TextLabel = Objects.Text(View.Root, "Medium", Theme.Small, {
        BackgroundColor3 = Colors.Text,
        TextColor3 = Colors.Base,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextWrapped = true,
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -20),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 6,
        Visible = false,
    })

    Layout.Round(Toast, 6)
    Layout.Pad(Toast, 16, 16, 10, 10)
    View.Parts.Toast = Toast
end

function Toast.Say(View: View, Text: string): ()
    local Toast: TextLabel? = View.Parts.Toast

    View.Messages += 1

    local Current: number = View.Messages

    if not Toast then
        return
    end

    Toast.Text = Strings.Plain(Text)
    Toast.Size = UDim2.fromOffset(math.clamp(Strings.Measure(Text) + 40, 160, math.min(View.Width - 40, 460)), 0)
    Toast.Visible = true
    Toast.BackgroundTransparency, Toast.TextTransparency = 1, 1
    Toast.Position = UDim2.new(0.5, 0, 1, -8)
    View:Animate(Toast, 0.16, {
        BackgroundTransparency = 0,
        TextTransparency = 0,
        Position = UDim2.new(0.5, 0, 1, -20),
    })
    task.delay(ToastSeconds, function(): ()
        if View.IsDead or Current ~= View.Messages then
            return
        end

        View:Animate(Toast, 0.2, {
            BackgroundTransparency = 1,
            TextTransparency = 1,
        })
        task.delay(0.2, function(): ()
            if not View.IsDead and Current == View.Messages then
                Toast.Visible = false
            end
        end)
    end)
end

return Toast
