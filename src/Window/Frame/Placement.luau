local Layout = require("@finalUNC/Window/Widgets/Layout")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View
local Margin: number = 8
local TopBar: number = 58
local MinWidth: number, MinHeight: number = 480, 340

local Placement = {
    BarHeight = 40,
    MiniWidth = 320,
    MiniHeight = 44,
}

function Placement.Screen(View: View): (number, number)
    local Size: Vector2 = View.Gui.AbsoluteSize

    if Size.X < 50 or Size.Y < 50 then
        local Camera: Camera? = workspace.CurrentCamera

        Size = Camera and Camera.ViewportSize or Vector2.new(1280, 720)
    end

    return Size.X, Size.Y
end

local function PickSize(Width: number, Height: number): (number, number)
    if Width < 860 or Height < 500 then
        return Width, Height
    end

    local Wide: number = math.clamp(Width * 0.646, 1240, 1640)
    local Tall: number = math.clamp(Height * 0.7225, 780, 1040)

    return math.floor(math.min(Wide, Width * 0.92)), math.floor(math.min(Tall, Height * 0.92, Height - TopBar - Margin))
end

function Placement.Fit(View: View): ()
    local Width: number, Height: number = Placement.Screen(View)

    if not View.IsPlaced then
        View.Width, View.Height = PickSize(Width, Height)
    end

    View.Width = math.clamp(View.Width, math.min(MinWidth, Width - Margin * 2), Width - Margin * 2)
    View.Height = math.clamp(View.Height, math.min(MinHeight, Height - Margin * 2), Height - Margin * 2)

    if not View.IsPlaced then
        View.X = math.floor((Width - View.Width) / 2)
        View.Y = math.floor((Height - View.Height) / 2)

        if View.Height <= Height - TopBar - Margin then
            View.Y = math.max(View.Y, TopBar)
        end
    end

    View.IsCompact = View.Width < 760 or View.Height < 440
    View.IsNarrow = View.Width < 620
end

function Placement.Anchor(View: View): ()
    local Width: number, Height: number = Placement.Screen(View)
    local Wide: number, Tall: number = View.Width, View.Height

    if View.IsMinimized then
        Wide, Tall = math.min(View.Width, Placement.MiniWidth), Placement.MiniHeight
    end

    View.X = math.clamp(View.X, Margin, math.max(Width - Wide - Margin, Margin))
    View.Y = math.clamp(View.Y, Margin, math.max(Height - Tall - Margin, Margin))

    if View.IsFolding then
        View.IsFolding = false
        View:Animate(View.Root, 0.18, {
            Position = UDim2.fromOffset(View.X, View.Y),
            Size = UDim2.fromOffset(Wide, Tall),
        })
    else
        Layout.Place(View.Root, View.X, View.Y, Wide, Tall)
    end
end

function Placement.Appear(View: View): ()
    local First: number = 0.95
    local Scale: UIScale = Objects.Make(Instance.new("UIScale"), View.Root, {
        Scale = View.IsStill and 1 or First,
    })

    if View.IsStill then
        return
    end

    View.Root.Position = UDim2.fromOffset(
        View.X + math.floor(View.Width * (1 - First) / 2),
        View.Y + math.floor(View.Height * (1 - First) / 2)
    )
    View:Animate(Scale, 0.22, {
        Scale = 1,
    })
    View:Animate(View.Root, 0.22, {
        Position = UDim2.fromOffset(View.X, View.Y),
    })
end

return Placement
