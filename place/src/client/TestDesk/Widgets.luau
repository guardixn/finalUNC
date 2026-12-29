--!strict
local Make = require(script.Parent.Parent.Core.Make)

local Letters: Font = Font.new("rbxasset://fonts/families/RobotoMono.json", Enum.FontWeight.Bold)

local Widgets = {}

function Widgets.Label(
    Parent: Instance,
    X: number,
    Y: number,
    Wide: number,
    Size: number,
    Color: Color3,
    Text: string
): TextLabel
    return Make(Instance.new("TextLabel"), Parent, {
        Position = UDim2.fromOffset(X, Y),
        Size = UDim2.fromOffset(Wide, Size * 1.2),
        BackgroundTransparency = 1,
        FontFace = Letters,
        TextSize = Size,
        TextColor3 = Color,
        TextXAlignment = Enum.TextXAlignment.Left,
        Text = Text
    })
end

function Widgets.Box(Parent: Instance, X: number, Y: number, Wide: number, Tall: number, Color: Color3): Frame
    return Make(Instance.new("Frame"), Parent, {
        Position = UDim2.fromOffset(X, Y),
        Size = UDim2.fromOffset(Wide, Tall),
        BackgroundColor3 = Color
    })
end

function Widgets.Page(Parent: Instance): Frame
    return Make(Instance.new("Frame"), Parent, {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1})
end

function Widgets.Write(Target: TextLabel, Text: string): ()
    if Target.Text ~= Text then
        Target.Text = Text
    end
end

return Widgets