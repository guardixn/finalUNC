local Objects = require("@finalUNC/Window/Widgets/Objects")

local Layout = {}

function Layout.Round(Object: Instance, Radius: number): ()
    Objects.Make(Instance.new("UICorner"), Object, {
        CornerRadius = UDim.new(0, Radius),
    })
end

function Layout.Outline(Object: Instance, Color: Color3, Thickness: number): UIStroke
    return Objects.Make(Instance.new("UIStroke"), Object, {
        Color = Color,
        Thickness = Thickness,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

function Layout.Pad(Object: Instance, Left: number, Right: number, Top: number, Bottom: number): UIPadding
    return Objects.Make(Instance.new("UIPadding"), Object, {
        PaddingLeft = UDim.new(0, Left),
        PaddingRight = UDim.new(0, Right),
        PaddingTop = UDim.new(0, Top),
        PaddingBottom = UDim.new(0, Bottom),
    })
end

function Layout.SetPad(Object: Instance, Left: number, Right: number): ()
    local Space: UIPadding? = Object:FindFirstChildOfClass("UIPadding")

    if Space then
        Space.PaddingLeft, Space.PaddingRight = UDim.new(0, Left), UDim.new(0, Right)
    end
end

function Layout.StackDown(Object: Instance, Gap: number): ()
    Objects.Make(Instance.new("UIListLayout"), Object, {
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, Gap),
    })
end

function Layout.StackAcross(Object: Instance, Gap: number, Side: Enum.HorizontalAlignment?): UIListLayout
    return Objects.Make(Instance.new("UIListLayout"), Object, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Side or Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, Gap),
    })
end

function Layout.Place(Object: GuiObject, X: number, Y: number, Width: number, Height: number): ()
    Object.Position = UDim2.fromOffset(X, Y)
    Object.Size = UDim2.fromOffset(math.max(Width, 0), math.max(Height, 0))
end

return Layout
