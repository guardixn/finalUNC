local Buttons = require("@finalUNC/Window/Widgets/Buttons")
local Icons = require("@finalUNC/Window/Widgets/Icons")
local Layout = require("@finalUNC/Window/Widgets/Layout")
local Links = require("@finalUNC/Report/Links")
local Mark = require("@finalUNC/Window/Frame/Mark")
local Objects = require("@finalUNC/Window/Widgets/Objects")
local Placement = require("@finalUNC/Window/Frame/Placement")
local Pointer = require("@finalUNC/Window/Frame/Pointer")
local Strings = require("@finalUNC/Window/Widgets/Strings")
local Strokes = require("@finalUNC/Window/Frame/Strokes")
local Theme = require("@finalUNC/Window/Theme")
local Types = require("@finalUNC/Types")
local WindowTypes = require("@finalUNC/Window/Types")

type View = WindowTypes.View

local TitleBar = {}

local Colors = Theme.Colors

function TitleBar.Build(View: View): ()
    local Info: Types.Info = View.Settings.Info
    local About: string = `{Theme.Title} {Info.Version}   {Info.Executor} {Info.ExecutorVersion}   Roblox {Info.Roblox}`
    local Bar: Frame = Objects.Box(View.Root, {
        ZIndex = 3,
    })
    local Brand: Frame = Objects.Box(Bar, {
        ClipsDescendants = true,
    })
    local Controls: Frame = Objects.Box(Bar, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -8, 0, 0),
        Size = UDim2.new(0, 208, 0, Placement.BarHeight),
    })

    local function NewControl(Name: string, Order: number, Icon: string, Size: number, Action: () -> ()): TextButton
        local Object: TextButton = Buttons.New(View, Controls, {
            Name = Name,
            Text = Name == "Help" and "?" or "",
            TextColor3 = Colors.Muted,
            TextXAlignment = Enum.TextXAlignment.Center,
            LayoutOrder = Order,
            BackgroundColor3 = Colors.Base,
            Size = UDim2.fromOffset(32, 28),
        }, Action)

        Layout.Round(Object, 6)
        Buttons.Hover(View, Object, Colors.Base, Colors.Raise)

        if Icon ~= "" then
            Icons.Use(Object, Icon, Size)
        end

        return Object
    end

    Layout.StackAcross(Brand, 12)
    Layout.StackAcross(Controls, 2, Enum.HorizontalAlignment.Right)
    Mark.New(Brand, 1)

    local Brief: TextLabel = Objects.Text(Brand, "Strong", Theme.Large, {
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 32),
        LayoutOrder = 2,
    })
    local AboutLabel: TextLabel = Objects.Text(Brand, "Body", Theme.Small, {
        Text = Strings.Plain(string.gsub(About, "%c", " ")),
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 24),
        TextColor3 = Colors.Muted,
        LayoutOrder = 3,
    })
    local Discord: TextButton = NewControl("Discord", 0, "", 0, function(): ()
        View:Copy(function(): string
            return `https://{Links.All[1].Address}`
        end, `the Discord link {Links.All[1].Address}`)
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

    Discord.Text = Links.All[1].Name
    Discord.Size = UDim2.fromOffset(68, 28)

    if not Icons.Exist() then
        Strokes.Grid(Grid)
        Strokes.Cross(Close)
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
        MinimizeStroke = Strokes.Minimize(Minimize),
    }
    View:Listen(Bar.InputBegan, function(Input: InputObject): ()
        Pointer.Grab(View, Input, "Move")
    end)
end

return TitleBar
