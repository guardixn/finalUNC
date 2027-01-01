--!strict
local Players: Players = game:GetService("Players")

local Make = require(script.Parent.Make)

export type Hint = {
    Gui: ScreenGui,
    Words: TextLabel,
    Bar: Frame
}

local Dark: Color3, Raised: Color3 = Color3.fromRGB(23, 24, 26), Color3.fromRGB(51, 54, 59)
local Bright: Color3 = Color3.fromRGB(242, 242, 243)

local Hint = {Dark = Dark, Raised = Raised, Bright = Bright}

function Hint.Text(Parent: Instance, Properties: {[string]: any}, Class: string?): any
    local Label: any = Make(Instance.new((Class or "TextLabel") :: any), nil, {
        BackgroundTransparency = Class and 0 or 1,
        BackgroundColor3 = Raised,
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.fromOffset(0, 32),
        FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.SemiBold),
        TextColor3 = Bright,
        TextSize = 18
    })
    if Class then
        Make(Instance.new("UICorner"), Label, {CornerRadius = UDim.new(0, 6)})
        Make(Instance.new("UIPadding"), Label, {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)})
    end

    return Make(Label, Parent, Properties)
end

-- A small bar at the bottom of the screen, with a text and one button
function Hint.New(Name: string, Action: string, Press: () -> ()): Hint
    local Gui: ScreenGui = Make(Instance.new("ScreenGui"), nil, {
        Name = `{Name}Hint`,
        ResetOnSpawn = false,
        Enabled = false,
        DisplayOrder = 2
    })
    local Bar: Frame = Make(Instance.new("Frame"), Gui, {
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -24),
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundColor3 = Dark,
        BackgroundTransparency = 0.1
    })
    Make(Instance.new("UICorner"), Bar, {CornerRadius = UDim.new(0, 8)})
    Make(Instance.new("UIPadding"), Bar, {
        PaddingLeft = UDim.new(0, 14),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8)
    })
    Make(Instance.new("UIListLayout"), Bar, {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 12)
    })

    local Words: TextLabel = Hint.Text(Bar, {Text = "", LayoutOrder = 1})
    local Button: TextButton = Hint.Text(Bar, {Text = Action, LayoutOrder = 9}, "TextButton")
    Button.Activated:Connect(function()
        Press()
    end)
    Gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

    return {Gui = Gui, Words = Words, Bar = Bar}
end

function Hint.Show(Target: Hint, Words: string?): ()
    if Target.Gui.Enabled ~= (Words ~= nil) then
        Target.Gui.Enabled = Words ~= nil
    end

    if Words and Target.Words.Text ~= Words then
        Target.Words.Text = Words
    end
end

return Hint
