local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Safe = require("@finalUNC/Shared/Safe")
local Theme = require("@finalUNC/Window/Theme")
local WindowTypes = require("@finalUNC/Window/Types")

type Weight = WindowTypes.Weight

local Icons = {}

local Colors = Theme.Colors
local IconSize: number = 18

local function MeasureIcon(): number
    local Params: GetTextBoundsParams = Instance.new("GetTextBoundsParams")

    Params.Text, Params.Size, Params.Width = "circle-x", IconSize, 1000
    Params.Font = Theme.Fonts.Icon :: Font

    return game:GetService("TextService"):GetTextBoundsAsync(Params).X
end

-- The icon font belongs to Roblox and its place can change. Without it an icon name is a long word, so the window draws dots
function Icons.Find(): ()
    local Success: boolean, Width: unknown = Safe.Within(1, MeasureIcon)

    if not Success or type(Width) ~= "number" or Width <= 0 or Width > IconSize * 1.5 then
        Theme.Fonts.Icon, Theme.Fonts.IconLine = nil, nil
    end
end

function Icons.Exist(): boolean
    return Theme.Fonts.Icon ~= nil
end

function Icons.Use(Object: TextButton, Icon: string, Size: number): ()
    if Icons.Exist() then
        Object.Text, Object.TextSize = Icon, Size
        Objects.SetFont(Object, "Icon")
    end
end

function Icons.New(Parent: Instance): WindowTypes.Icon
    if Icons.Exist() then
        return {
            Object = Objects.Text(Parent, "Icon", IconSize, {
                TextXAlignment = Enum.TextXAlignment.Center,
            }),
        }
    end

    local Object: TextLabel = Objects.Text(Parent, "Strong", IconSize, {
        BackgroundColor3 = Colors.Green,
    })

    Layout.Round(Object, 7)

    return {
        Object = Object,
        Ring = Layout.Outline(Object, Colors.Green, 2),
    }
end

local function DrawDot(Icon: WindowTypes.Icon, Ring: UIStroke, Look: WindowTypes.Look, X: number, Y: number): ()
    local IsSolid: boolean = Look.Fill == "Full"
    local Inset: number, Size: number = IsSolid and 0 or 2, IsSolid and 14 or 10

    Icon.Object.BackgroundColor3 = Look.Color
    Icon.Object.BackgroundTransparency = Look.Fill == "Ring" and 1 or 0
    Ring.Enabled = not IsSolid
    Ring.Color = Look.Color
    Layout.Place(Icon.Object, X + Inset, Y + Inset, Size, Size)

    if Icon.Half then
        Icon.Half.Enabled = Look.Fill == "Half"
    elseif Look.Fill == "Half" then
        Icon.Half = Objects.Make(Instance.new("UIGradient"), Icon.Object, {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.5, 0),
                NumberSequenceKeypoint.new(0.501, 1),
                NumberSequenceKeypoint.new(1, 1),
            }),
        })
    end
end

function Icons.Draw(Icon: WindowTypes.Icon, State: WindowTypes.LookName, X: number, Y: number): ()
    local Look: WindowTypes.Look = Theme.Looks[State] or Theme.Looks.Waiting
    local Weight: Weight = Look.Fill == "Ring" and "IconLine" or "Icon"

    if Icon.Ring then
        DrawDot(Icon, Icon.Ring, Look, X, Y)
        return
    end

    Icon.Object.Text = Look.Icon
    Icon.Object.TextColor3 = Look.Color
    Objects.SetFont(Icon.Object, Weight)
    Layout.Place(Icon.Object, X - 2, Y - 2, IconSize, IconSize)
end

function Icons.NewSign(Parent: Instance): { Frame }
    local Sign: { Frame } = {}

    for Stroke: number = 1, 2 do
        Sign[Stroke] = Objects.Box(Parent, {
            BackgroundColor3 = Colors.Muted,
        })
    end

    return Sign
end

function Icons.DrawSign(Sign: { Frame }, IsOpen: boolean, X: number, Y: number, Move: WindowTypes.Move?): ()
    local Rotation: number = IsOpen and 90 or 0

    Layout.Place(Sign[1], X, Y + 4, 10, 2)
    Layout.Place(Sign[2], X + 4, Y, 2, 10)

    if Move then
        Move(Sign[2], {
            Rotation = Rotation,
        })
    else
        Sign[2].Rotation = Rotation
    end
end

return Icons
