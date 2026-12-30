local Mark = require("@finalUNC/Core/Window/Mark")
local Report = require("@finalUNC/Core/Report")
local Theme = require("@finalUNC/Core/Window/Theme")
local Types = require("@finalUNC/Types")
local Widgets = require("@finalUNC/Core/Window/Widgets")
local WindowTypes = require("@finalUNC/Core/Window/Types")

type View = WindowTypes.View

local Frame = {
    BarHeight = 40,
    MiniWidth = 320,
    MiniHeight = 44,
}

local Colors = Theme.Colors
local Margin: number = 8
local TopBar: number = 58
local MinWidth: number, MinHeight: number = 480, 340
local ToastSeconds: number = 3

local function NewStroke(Parent: Instance, Properties: WindowTypes.Properties): Frame
    Properties.BackgroundColor3 = Properties.BackgroundColor3 or Colors.Muted
    Properties.AnchorPoint = Vector2.new(0.5, 0.5)
    Properties.Position = Properties.Position or UDim2.fromScale(0.5, 0.5)
    Properties.Size = Properties.Size or UDim2.fromOffset(12, 2)

    return Widgets.Box(Parent, Properties)
end

local function DrawGrid(Parent: Instance): ()
    for Index: number = 0, 3 do
        NewStroke(Parent, {
            Position = UDim2.new(0.5, Index % 2 * 8 - 4, 0.5, math.floor(Index / 2) * 8 - 4),
            Size = UDim2.fromOffset(5, 5),
        })
    end
end

local function DrawCross(Parent: Instance): ()
    for _, Rotation: number in { 45, 135 } do
        NewStroke(Parent, {
            Rotation = Rotation,
        })
    end
end

local function DrawMinimize(Parent: Instance): Frame?
    if Widgets.HasIcons() then
        return nil
    end

    NewStroke(Parent, {})

    return NewStroke(Parent, {
        Rotation = 90,
        Visible = false,
    })
end

local function BuildBar(View: View): ()
    local Info: Types.Info = View.Settings.Info
    local About: string = `{Theme.Title} {Info.Version}   {Info.Executor} {Info.ExecutorVersion}   Roblox {Info.Roblox}`
    local Bar: Frame = Widgets.Box(View.Root, {
        ZIndex = 3,
    })
    local Brand: Frame = Widgets.Box(Bar, {
        ClipsDescendants = true,
    })
    local Controls: Frame = Widgets.Box(Bar, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -8, 0, 0),
        Size = UDim2.new(0, 208, 0, Frame.BarHeight),
    })

    local function NewControl(Name: string, Order: number, Icon: string, Size: number, Action: () -> ()): TextButton
        local Object: TextButton = Widgets.Button(View, Controls, {
            Name = Name,
            Text = Name == "Help" and "?" or "",
            TextColor3 = Colors.Muted,
            TextXAlignment = Enum.TextXAlignment.Center,
            LayoutOrder = Order,
            BackgroundColor3 = Colors.Base,
            Size = UDim2.fromOffset(32, 28),
        }, Action)

        Widgets.Round(Object, 6)
        Widgets.Hover(View, Object, Colors.Base, Colors.Raise)

        if Icon ~= "" then
            Widgets.UseIcon(Object, Icon, Size)
        end

        return Object
    end

    Widgets.StackAcross(Brand, 12)
    Widgets.StackAcross(Controls, 2, Enum.HorizontalAlignment.Right)
    Mark.New(Brand, 1)

    local Brief: TextLabel = Widgets.Text(Brand, "Strong", Theme.Large, {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 32),
        LayoutOrder = 2,
    })
    local AboutLabel: TextLabel = Widgets.Text(Brand, "Body", Theme.Small, {
        Text = Widgets.Plain(string.gsub(About, "%c", " ")),
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 24),
        TextColor3 = Colors.Muted,
        LayoutOrder = 3,
    })
    local Discord: TextButton = NewControl("Discord", 0, "", 0, function(): ()
        View:Copy(function(): string
            return `https://{Report.Links[1].Address}`
        end, `the Discord link {Report.Links[1].Address}`)
    end)
    local Grid: TextButton = NewControl("Grid", 1, "four-squares-grid", 18, function(): ()
        View:ShowOverview()
    end)
    local Help: TextButton = NewControl("Help", 2, "circle-question", 18, function(): ()
        View:ShowGuide()
    end)
    local Minimize: TextButton = NewControl("Minimize", 3, "minus", 22, function(): ()
        View:Toggle()
    end)
    local Close: TextButton = NewControl("Close", 4, "x-small", 24, function(): ()
        View:Destroy()
    end)

    Discord.Text = Report.Links[1].Name
    Discord.Size = UDim2.fromOffset(68, 28)

    if not Widgets.HasIcons() then
        DrawGrid(Grid)
        DrawCross(Close)
    end

    View.Parts.Bar = {
        Object = Bar,
        Brand = Brand,
        Brief = Brief,
        About = AboutLabel,
        Discord = Discord,
        Grid = Grid,
        Help = Help,
        Minimize = Minimize,
        MinimizeStroke = DrawMinimize(Minimize),
    }
    View:Listen(Bar.InputBegan, function(Input: InputObject): ()
        Frame.Grab(View, Input, "Move")
    end)
end

local function BuildToast(View: View): ()
    local Toast: TextLabel = Widgets.Text(View.Root, "Medium", Theme.Small, {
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

    Widgets.Round(Toast, 6)
    Widgets.Pad(Toast, 16, 16, 10, 10)
    View.Parts.Toast = Toast
end

local function BuildGrip(View: View): ()
    local Grip: TextButton = Widgets.Button(View, View.Root, {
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
        NewStroke(Grip, {
            BackgroundColor3 = Colors.Scroll,
            Position = UDim2.new(1, -3 - Stroke * 3, 1, -3 - Stroke * 3),
            Size = UDim2.fromOffset(Stroke * 6 - 1, 1),
            Rotation = -45,
        })
    end

    View:Listen(Grip.InputBegan, function(Input: InputObject): ()
        Frame.Grab(View, Input, "Resize")
    end)
end

local function BuildInput(View: View): ()
    local Input: UserInputService = game:GetService("UserInputService")

    View.IsTouch = Input.TouchEnabled and not Input.MouseEnabled
    View:Listen(Input.InputChanged, function(Current: InputObject): ()
        Frame.Drag(View, Current)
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

function Frame.NewRoot(): (ScreenGui, Frame, Frame)
    local Gui: ScreenGui = Widgets.Make(Instance.new("ScreenGui"), nil, {
        Name = Theme.Title,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        AutoLocalize = false,
        DisplayOrder = 1000000,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    })
    local Root: Frame = Widgets.Box(Gui, {
        BackgroundColor3 = Colors.Base,
        Active = true,
        ClipsDescendants = true,
    })
    local Halo: Frame = Widgets.Box(nil, {
        Size = UDim2.fromScale(1, 1),
    })

    Widgets.Round(Root, 8)
    Widgets.Outline(Root, Colors.Border, 1)
    Widgets.Round(Halo, 6)
    Widgets.Outline(Halo, Colors.Accent, 2)

    return Gui, Root, Halo
end

function Frame.Build(View: View): ()
    View:Listen(View.Gui.Destroying, function(): ()
        View:Destroy()
    end)
    View:Guard("title bar", BuildBar)
    View:Guard("messages", BuildToast)
    View:Guard("resize grip", BuildGrip)
    View:Guard("input", BuildInput)
end

function Frame.Screen(View: View): (number, number)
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

function Frame.Fit(View: View): ()
    local Width: number, Height: number = Frame.Screen(View)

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

function Frame.Anchor(View: View): ()
    local Width: number, Height: number = Frame.Screen(View)
    local Wide: number, Tall: number = View.Width, View.Height

    if View.IsMinimized then
        Wide, Tall = math.min(View.Width, Frame.MiniWidth), Frame.MiniHeight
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
        Widgets.Place(View.Root, View.X, View.Y, Wide, Tall)
    end
end

function Frame.Appear(View: View): ()
    local First: number = 0.95
    local Scale: UIScale = Widgets.Make(Instance.new("UIScale"), View.Root, {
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

function Frame.Arrange(View: View): ()
    local Bar, Grip: TextButton? = View.Parts.Bar, View.Parts.Grip
    local Width: number = View.IsMinimized and math.min(View.Width, Frame.MiniWidth) or View.Width
    local HasActions: boolean = View.IsCompact and not View.IsNarrow and not View.IsMinimized
    local HasDiscord: boolean = not View.IsCompact and not View.IsMinimized
    local Reserved: number = HasActions and 454 or HasDiscord and 234 or 164

    Frame.Anchor(View)

    if Grip then
        Grip.Visible = not View.IsMinimized
    end

    if not Bar then
        return
    end

    Widgets.Place(Bar.Object, 0, 0, Width, Frame.BarHeight)
    Widgets.Place(Bar.Brand, View.IsCompact and 14 or 20, 0, Width - Reserved, Frame.BarHeight)
    Bar.About.Visible = HasDiscord
    Bar.Discord.Visible = HasDiscord
    Bar.Brief.Visible = View.IsCompact or View.IsMinimized
    Bar.Grid.Visible = View.IsCompact and not View.IsMinimized
    Bar.Help.Visible = not View.IsMinimized

    if Bar.MinimizeStroke then
        Bar.MinimizeStroke.Visible = View.IsMinimized
    else
        Bar.Minimize.Text = View.IsMinimized and "plus-small" or "minus"
    end
end

function Frame.Grab(View: View, Input: InputObject, Mode: "Move" | "Resize"): ()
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

function Frame.Drag(View: View, Input: InputObject): ()
    local Held: WindowTypes.Held? = View.Held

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

function Frame.Say(View: View, Text: string): ()
    local Toast: TextLabel? = View.Parts.Toast

    View.Messages += 1

    local Current: number = View.Messages

    if not Toast then
        return
    end

    Toast.Text = Widgets.Plain(Text)
    Toast.Size = UDim2.fromOffset(math.clamp(Widgets.Measure(Text) + 40, 160, math.min(View.Width - 40, 460)), 0)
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

return Frame
