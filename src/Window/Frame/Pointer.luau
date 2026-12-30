local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Placement = require("@finalUNC/Window/Frame/Placement")
local Strokes = require("@finalUNC/Window/Frame/Strokes")
local Theme = require("@finalUNC/Window/Theme")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local Pointer = {}

local Colors = Theme.Colors

function Pointer.BuildGrip(View: View): ()
    local Grip: TextButton = Buttons.New(View, View.Root, {
        Name = "Resize",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.fromScale(1, 1),
        Size = UDim2.fromOffset(20, 20),
        Selectable = false,
        Modal = true,
        ZIndex = 5,
    }, function(): () end)

    View.Parts.Grip = Grip

    for Stroke: number = 1, 2 do
        Strokes.New(Grip, {
            BackgroundColor3 = Colors.Scroll,
            Position = UDim2.new(1, -3 - Stroke * 3, 1, -3 - Stroke * 3),
            Size = UDim2.fromOffset(Stroke * 6 - 1, 1),
            Rotation = -45,
        })
    end

    View:Listen(Grip.InputBegan, function(Input: InputObject): ()
        Pointer.Grab(View, Input, "Resize")
    end)
end

function Pointer.BuildInput(View: View): ()
    local Input: UserInputService = game:GetService("UserInputService")

    View.IsTouch = Input.TouchEnabled and not Input.MouseEnabled
    View:Listen(Input.InputChanged, function(Current: InputObject): ()
        Pointer.Drag(View, Current)
    end)
    View:Listen(Input.InputEnded, function(Current: InputObject): ()
        local Held: WindowTypes.Held? = View.Held

        if Held and (Current == Held.Input or Current.UserInputType == Held.Input.UserInputType) then
            View.Held = nil
        end
    end)
    View:Listen(View.Root.MouseEnter, function(): ()
        View.IsHovered = true
    end)
    View:Listen(View.Root.MouseLeave, function(): ()
        View.IsHovered = false
    end)
    View:Listen(Input.InputBegan, function(Current: InputObject): ()
        local Code: Enum.KeyCode = Current.KeyCode
        local Distance: number = Code == Enum.KeyCode.Down and 1 or Code == Enum.KeyCode.Up and -1 or 0

        if Distance ~= 0 and View.IsHovered and not View.IsMinimized and not Input:GetFocusedTextBox() then
            View:Step(Distance)
        end
    end)
end

function Pointer.Grab(View: View, Input: InputObject, Mode: "Move" | "Resize"): ()
    if Input.UserInputType ~= Enum.UserInputType.MouseButton1 and Input.UserInputType ~= Enum.UserInputType.Touch then
        return
    end

    View.Held = {
        Input = Input,
        Mode = Mode,
        FromX = Input.Position.X,
        FromY = Input.Position.Y,
        X = View.X,
        Y = View.Y,
        Width = View.Width,
        Height = View.Height,
    }
end

function Pointer.Drag(View: View, Input: InputObject): ()
    local Held: WindowTypes.Held? = View.Held

    if not Held or Input ~= Held.Input and Input.UserInputType ~= Enum.UserInputType.MouseMovement then
        return
    end

    local Right: number, Down: number = Input.Position.X - Held.FromX, Input.Position.Y - Held.FromY

    View.IsPlaced = true

    if Held.Mode == "Move" then
        View.X, View.Y = Held.X + Right, Held.Y + Down
        Placement.Anchor(View)
        return
    end

    View.Width, View.Height = Held.Width + Right, Held.Height + Down
    View:Arrange()
end

return Pointer
