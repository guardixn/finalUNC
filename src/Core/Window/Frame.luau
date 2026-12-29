local Theme: {[string]: any} = Import("Core/Window/Theme")
local Widgets: {[string]: any} = Import("Core/Window/Widgets")

local Frame: {[string]: any} = {
    BarHeight = 40,
    MiniWidth = 320,
    MiniHeight = 44
}

local Colors: {[string]: Color3} = Theme.Colors
local Margin: number = 8
local MinWidth: number, MinHeight: number = 480, 340
local ToastSeconds: number = 3

local function BuildGrid(Parent: any): ()
    for Index: number = 0, 3 do
        Widgets.Box(Parent, {
            BackgroundColor3 = Colors.Muted,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, Index % 2 * 8 - 4, 0.5, math.floor(Index / 2) * 8 - 4),
            Size = UDim2.fromOffset(5, 5)
        })
    end
end

local function BuildStrokes(View: any, Parent: any, Name: string, IsCross: boolean): ()
    for Stroke: number = 1, 2 do
        View.Parts[`{Name}{Stroke}`] = Widgets.Box(Parent, {
            BackgroundColor3 = Colors.Muted,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(12, 2),
            Rotation = IsCross and Stroke * 90 - 45 or (Stroke - 1) * 90,
            Visible = IsCross or Stroke == 1
        })
    end
end

local function BuildControls(View: any): ()
    local Parts: any = View.Parts
    local Controls: any = Widgets.Box(Parts.Bar, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -8, 0, 0),
        Size = UDim2.new(0, 136, 0, Frame.BarHeight)
    })

    local Actions: {{any}} = {
        {"Grid", function(): ()
            View:ShowOverview()
        end},
        {"Help", function(): ()
            View:ShowGuide()
        end},
        {"Minimize", function(): ()
            View:Toggle()
        end},
        {"Close", function(): ()
            View:Destroy()
        end}
    }

    Widgets.Stack(Controls, "Horizontal", 2, "Right")

    for Order: number, v: {any} in Actions do
        local Object: any = Widgets.Button(View, Controls, {
            Name = v[1],
            Text = v[1] == "Help" and "?" or "",
            TextColor3 = Colors.Muted,
            TextXAlignment = Enum.TextXAlignment.Center,
            LayoutOrder = Order,
            BackgroundColor3 = Colors.Base,
            Size = UDim2.fromOffset(32, 28)
        }, v[2])

        Widgets.Round(Object, 6)
        Widgets.Hover(View, Object, Colors.Base, Colors.Raise)
        Parts[v[1]] = Object
    end

    BuildGrid(Parts.Grid)
    BuildStrokes(View, Parts.Minimize, "Minimize", false)
    BuildStrokes(View, Parts.Close, "Close", true)
end

local function BuildBar(View: any): ()
    local Parts: any = View.Parts
    local Info: any = View.Settings.Info
    local About: string = `{Info.Version}   {Info.Executor} {Info.ExecutorVersion}   Roblox {Info.Roblox}`

    Parts.Bar = Widgets.Box(Parts.Root, {
        ZIndex = 3
    })
    Parts.Brand = Widgets.Box(Parts.Bar, {
        ClipsDescendants = true
    })
    Widgets.Stack(Parts.Brand, "Horizontal", 12)
    Widgets.Text(Parts.Brand, "Strong", Theme.Small, {
        Text = Theme.Title,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 24),
        LayoutOrder = 1
    })
    Parts.Brief = Widgets.Text(Parts.Brand, "Strong", Theme.Large, {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 32),
        LayoutOrder = 2
    })
    Parts.About = Widgets.Text(Parts.Brand, "Body", Theme.Small, {
        Text = Widgets.Plain(string.gsub(About, "%c", " ")),
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 24),
        TextColor3 = Colors.Muted,
        LayoutOrder = 3
    })
    BuildControls(View)
    View:Listen(Parts.Bar.InputBegan, function(Input: any): ()
        Frame.Grab(View, Input, "Move")
    end)
end

local function BuildToast(View: any): ()
    local Toast: any = Widgets.Text(View.Parts.Root, "Medium", Theme.Small, {
        BackgroundColor3 = Colors.Text,
        TextColor3 = Colors.Base,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextWrapped = true,
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -20),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 6,
        Visible = false
    })

    Widgets.Round(Toast, 6)
    Widgets.Pad(Toast, 16, 16, 10, 10)
    View.Parts.Toast = Toast
end

local function BuildGrip(View: any): ()
    local Grip: any = Widgets.Button(View, View.Parts.Root, {
        Name = "Resize",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.fromScale(1, 1),
        Size = UDim2.fromOffset(20, 20),
        Selectable = false,
        Modal = true,
        ZIndex = 5
    }, function(): () end)

    View.Parts.Grip = Grip

    for Stroke: number = 1, 2 do
        Widgets.Box(Grip, {
            BackgroundColor3 = Colors.Scroll,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(1, -3 - Stroke * 3, 1, -3 - Stroke * 3),
            Size = UDim2.fromOffset(Stroke * 6 - 1, 1),
            Rotation = -45
        })
    end

    View:Listen(Grip.InputBegan, function(Input: any): ()
        Frame.Grab(View, Input, "Resize")
    end)
end

local function BuildInput(View: any): ()
    local Input: any = game:GetService("UserInputService")
    local Root: any = View.Parts.Root

    View.IsTouch = Input.TouchEnabled and not Input.MouseEnabled
    View:Listen(Input.InputChanged, function(Current: any): ()
        Frame.Drag(View, Current)
    end)
    View:Listen(Input.InputEnded, function(Current: any): ()
        if View.Held and (Current == View.Held.Input or Current.UserInputType == View.Held.Input.UserInputType) then
            View.Held = nil
        end
    end)
    View:Listen(Root.MouseEnter, function(): ()
        View.IsHovered = true
    end)
    View:Listen(Root.MouseLeave, function(): ()
        View.IsHovered = false
    end)
    View:Listen(Input.InputBegan, function(Current: any): ()
        local Code: any = Current.KeyCode
        local Distance: number = Code == Enum.KeyCode.Down and 1 or Code == Enum.KeyCode.Up and -1 or 0

        if Distance ~= 0 and View.IsHovered and not View.IsMinimized and not Input:GetFocusedTextBox() then
            View:Step(Distance)
        end
    end)
end

function Frame.Build(View: any): ()
    local Gui: any = Widgets.Make("ScreenGui", nil, {
        Name = Theme.Title,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        AutoLocalize = false,
        DisplayOrder = 1000000,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    })

    local Root: any = Widgets.Box(Gui, {
        BackgroundColor3 = Colors.Base,
        Active = true,
        ClipsDescendants = true
    })

    View.Gui, View.Parts.Root = Gui, Root
    Widgets.Round(Root, 8)
    Widgets.Outline(Root, Colors.Border, 1)
    View.Halo = Widgets.Box(nil, {
        Size = UDim2.fromScale(1, 1)
    })
    Widgets.Round(View.Halo, 6)
    Widgets.Outline(View.Halo, Colors.Accent, 2)
    View:Listen(Gui.Destroying, function(): ()
        View:Destroy()
    end)
    View:Guard("title bar", BuildBar)
    View:Guard("messages", BuildToast)
    View:Guard("resize grip", BuildGrip)
    View:Guard("input", BuildInput)
end

function Frame.Screen(View: any): (number, number)
    local Size: any = View.Gui.AbsoluteSize

    if Size.X < 50 or Size.Y < 50 then
        local Camera: any = workspace.CurrentCamera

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

    return math.floor(math.min(Wide, Width * 0.92)), math.floor(math.min(Tall, Height * 0.92))
end

function Frame.Fit(View: any): ()
    local Width: number, Height: number = Frame.Screen(View)

    if not View.IsPlaced then
        View.Width, View.Height = PickSize(Width, Height)
    end

    View.Width = math.clamp(View.Width, math.min(MinWidth, Width - Margin * 2), Width - Margin * 2)
    View.Height = math.clamp(View.Height, math.min(MinHeight, Height - Margin * 2), Height - Margin * 2)

    if not View.IsPlaced then
        View.X = math.floor((Width - View.Width) / 2)
        View.Y = math.floor((Height - View.Height) / 2)
    end

    View.IsCompact = View.Width < 760 or View.Height < 440
    View.IsNarrow = View.Width < 620
end

function Frame.Anchor(View: any): ()
    local Width: number, Height: number = Frame.Screen(View)
    local Wide: number, Tall: number = View.Width, View.Height

    if View.IsMinimized then
        Wide, Tall = math.min(View.Width, Frame.MiniWidth), Frame.MiniHeight
    end

    View.X = math.clamp(View.X, Margin, math.max(Width - Wide - Margin, Margin))
    View.Y = math.clamp(View.Y, Margin, math.max(Height - Tall - Margin, Margin))
    Widgets.Place(View.Parts.Root, View.X, View.Y, Wide, Tall)
end

function Frame.Arrange(View: any): ()
    local Parts: any = View.Parts
    local Width: number = View.IsMinimized and math.min(View.Width, Frame.MiniWidth) or View.Width
    local HasActions: boolean = View.IsCompact and not View.IsNarrow and not View.IsMinimized

    Frame.Anchor(View)
    Widgets.Place(Parts.Bar, 0, 0, Width, Frame.BarHeight)
    Widgets.Place(Parts.Brand, View.IsCompact and 14 or 20, 0, Width - (HasActions and 454 or 164), Frame.BarHeight)
    Parts.About.Visible = not View.IsCompact and not View.IsMinimized
    Parts.Brief.Visible = View.IsCompact or View.IsMinimized
    Parts.Grid.Visible = View.IsCompact and not View.IsMinimized
    Parts.Help.Visible = not View.IsMinimized
    Parts.Minimize2.Visible = View.IsMinimized

    if Parts.Grip then
        Parts.Grip.Visible = not View.IsMinimized
    end
end

function Frame.Grab(View: any, Input: any, Mode: string): ()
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
        Height = View.Height
    }
end

function Frame.Drag(View: any, Input: any): ()
    local Held: any = View.Held

    if not Held or Input ~= Held.Input and Input.UserInputType ~= Enum.UserInputType.MouseMovement then
        return
    end

    local Right: number, Down: number = Input.Position.X - Held.FromX, Input.Position.Y - Held.FromY

    View.IsPlaced = true

    if Held.Mode == "Move" then
        View.X, View.Y = Held.X + Right, Held.Y + Down
        Frame.Anchor(View)
        return
    end

    View.Width, View.Height = Held.Width + Right, Held.Height + Down
    View:Arrange()
end

function Frame.Say(View: any, Text: string): ()
    local Toast: any = View.Parts.Toast

    View.Messages += 1

    local Current: number = View.Messages

    if not Toast then
        return
    end

    Toast.Text = Widgets.Plain(Text)
    Toast.Size = UDim2.fromOffset(math.clamp(Widgets.Measure(Text) + 40, 160, math.min(View.Width - 40, 460)), 0)
    Toast.Visible = true
    Toast.BackgroundTransparency, Toast.TextTransparency = 0.6, 0.6
    View:Animate(Toast, 0.12, {
        BackgroundTransparency = 0,
        TextTransparency = 0
    })
    task.delay(ToastSeconds, function(): ()
        if not View.IsDead and Current == View.Messages then
            Toast.Visible = false
        end
    end)
end

return Frame