local Theme = require("@finalUNC/Window/Theme")
local WindowTypes = require("@finalUNC/Window/Types")

type Properties = WindowTypes.Properties
type Weight = WindowTypes.Weight

local Objects = {}

local Colors = Theme.Colors

local function Assign(Object: any, Key: string, Value: any): ()
    Object[Key] = Value
end

function Objects.Make<T>(Object: T & Instance, Parent: Instance?, Properties: Properties): T
    for Key: string, Value: any in Properties do
        pcall(Assign, Object, Key, Value)
    end

    Object.Parent = Parent

    return Object
end

function Objects.Fill<T>(Object: T & Instance, Parent: Instance?, Properties: Properties): T
    Properties.BorderSizePixel = 0
    Properties.BackgroundTransparency = Properties.BackgroundTransparency or Properties.BackgroundColor3 and 0 or 1

    return Objects.Make(Object, Parent, Properties)
end

function Objects.Write<T>(Object: T & Instance, Parent: Instance?, Weight: Weight, Size: number, Properties: Properties): T
    Properties.FontFace = Theme.Fonts[Weight]
    Properties.TextSize = Size
    Properties.TextColor3 = Properties.TextColor3 or Colors.Text
    Properties.TextXAlignment = Properties.TextXAlignment or Enum.TextXAlignment.Left
    Properties.Text = Properties.Text or ""
    Properties.RichText = false
    Properties.AutoLocalize = false

    return Objects.Fill(Object, Parent, Properties)
end

function Objects.Box(Parent: Instance?, Properties: Properties): Frame
    return Objects.Fill(Instance.new("Frame"), Parent, Properties)
end

function Objects.Text(Parent: Instance, Weight: Weight, Size: number, Properties: Properties): TextLabel
    return Objects.Write(Instance.new("TextLabel"), Parent, Weight, Size, Properties)
end

function Objects.SetFont(Object: TextLabel | TextButton, Weight: Weight): ()
    local Font: Font? = Theme.Fonts[Weight]

    if Font then
        Object.FontFace = Font
    end
end

function Objects.Paragraph(Parent: Instance, Weight: Weight, Size: number, Order: number, Color: Color3): TextLabel
    return Objects.Text(Parent, Weight, Size, {
        LayoutOrder = Order,
        TextColor3 = Color,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        AutomaticSize = Enum.AutomaticSize.Y,
        Size = UDim2.fromScale(1, 0),
    })
end

function Objects.Scroll(Parent: Instance): ScrollingFrame
    return Objects.Fill(Instance.new("ScrollingFrame"), Parent, {
        ScrollBarThickness = 6,
        ScrollBarImageColor3 = Colors.Scroll,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        CanvasSize = UDim2.new(),
        Selectable = false,
    })
end

return Objects
