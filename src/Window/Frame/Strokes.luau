local Icons = require("@finalUNC/Window/Widgets/Icons")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Theme = require("@finalUNC/Window/Theme")
local WindowTypes = require("@finalUNC/Window/Types")

local Strokes = {}

local Colors = Theme.Colors

function Strokes.New(Parent: Instance, Properties: WindowTypes.Properties): Frame
    Properties.BackgroundColor3 = Properties.BackgroundColor3 or Colors.Muted
    Properties.AnchorPoint = Vector2.new(0.5, 0.5)
    Properties.Position = Properties.Position or UDim2.fromScale(0.5, 0.5)
    Properties.Size = Properties.Size or UDim2.fromOffset(12, 2)

    return Objects.Box(Parent, Properties)
end

function Strokes.Grid(Parent: Instance): ()
    for Index: number = 0, 3 do
        Strokes.New(Parent, {
            Position = UDim2.new(0.5, Index % 2 * 8 - 4, 0.5, math.floor(Index / 2) * 8 - 4),
            Size = UDim2.fromOffset(5, 5),
        })
    end
end

function Strokes.Cross(Parent: Instance): ()
    for _, Rotation: number in { 45, 135 } do
        Strokes.New(Parent, {
            Rotation = Rotation,
        })
    end
end

function Strokes.Minimize(Parent: Instance): Frame?
    if Icons.Exist() then
        return nil
    end

    Strokes.New(Parent, {})

    return Strokes.New(Parent, {
        Rotation = 90,
        Visible = false,
    })
end

return Strokes
