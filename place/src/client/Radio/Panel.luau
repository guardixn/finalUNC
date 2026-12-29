--!strict
local Players: Players = game:GetService("Players")

local Make = require(script.Parent.Parent.Core.Make)

export type Panel = {
    Heading: TextLabel,
    Words: TextLabel
}

local ReadDistance: number = 26

local Panel = {ReadDistance = ReadDistance}

local function Line(Card: Frame, Top: number, Height: number, Color: Color3, Weight: Enum.FontWeight): TextLabel
    return Make(Instance.new("TextLabel"), Card, {
        Position = UDim2.fromScale(0.05, Top),
        Size = UDim2.fromScale(0.9, Height),
        BackgroundTransparency = 1,
        FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Weight),
        TextColor3 = Color,
        TextScaled = true,
        TextWrapped = true,
        Text = ""
    })
end

function Panel.New(Body: BasePart): Panel
    local Gui: BillboardGui = Make(Instance.new("BillboardGui"), nil, {
        Name = "Radio",
        Adornee = Body,
        Size = UDim2.new(5.6, 0, 1.7, 0),
        StudsOffsetWorldSpace = Vector3.new(0, 3.1, 0),
        MaxDistance = ReadDistance,
        LightInfluence = 0,
        ResetOnSpawn = false
    })
    local Card: Frame = Make(Instance.new("Frame"), Gui, {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(36, 24, 16),
        BackgroundTransparency = 0.18
    })
    Make(Instance.new("UICorner"), Card, {CornerRadius = UDim.new(0.14, 0)})
    Make(Instance.new("UIStroke"), Card, {Color = Color3.fromRGB(208, 156, 84), Thickness = 2})

    local Result: Panel = {
        Heading = Line(Card, 0.08, 0.3, Color3.fromRGB(255, 196, 112), Enum.FontWeight.ExtraBold),
        Words = Line(Card, 0.4, 0.52, Color3.fromRGB(255, 244, 226), Enum.FontWeight.SemiBold)
    }

    Gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

    return Result
end

function Panel.Write(Target: Panel, Heading: string, Words: string): ()
    if Target.Heading.Text ~= Heading then
        Target.Heading.Text = Heading
    end

    if Target.Words.Text ~= Words then
        Target.Words.Text = Words
    end
end

return Panel