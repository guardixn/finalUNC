--!strict
local GuiService: GuiService = game:GetService("GuiService")
local RunService: RunService = game:GetService("RunService")
local TweenService: TweenService = game:GetService("TweenService")

local Mark = require(script.Parent:WaitForChild("Mark"))
local Paint = require(script.Parent:WaitForChild("Paint"))

type Flake = {
    Object: Frame,
    X: number,
    Phase: number,
    Speed: number
}
export type Screen = {
    Gui: ScreenGui,
    Curtain: CanvasGroup,
    Bulbs: {Frame},
    Status: TextLabel,
    Snow: RBXScriptConnection?,
    Closing: boolean
}

local BulbCount: number = 11
local FlakeCount: number = 26
local FadeTime: number = 0.6
local MarkShare: number = 0.055
local MarkGap: number = 0.05
local Wood: Color3 = Color3.fromRGB(104, 64, 38)
local Unlit: Color3 = Color3.fromRGB(74, 48, 34)
local Cream: Color3 = Color3.fromRGB(255, 236, 206)
local Glows: {Color3} = {
    Color3.fromRGB(255, 190, 96),
    Color3.fromRGB(236, 92, 70),
    Color3.fromRGB(120, 196, 128)
}
local Title: Font = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
local Small: Font = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium)

local Screen = {}

local function AddWindow(Card: Frame): Frame
    local Glass: Frame = Paint.Box(Card, 0.5, 0.36, 0.94, 0.62, Color3.new(1, 1, 1), 2)
    Glass.ClipsDescendants = true
    Paint.Shade(
        Glass,
        ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(14, 24, 58)),
            ColorSequenceKeypoint.new(0.55, Color3.fromRGB(52, 70, 128)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 128, 164))
        })
    )

    Paint.Dot(Glass, 0.76, 0.24, 0.17, Color3.fromRGB(240, 238, 220), 2)
    Paint.Round(Paint.Box(Glass, 0.2, 1.1, 0.9, 0.7, Color3.fromRGB(150, 172, 214), 2), 0.5)
    Paint.Round(Paint.Box(Glass, 0.8, 1.14, 1, 0.66, Color3.fromRGB(196, 212, 240), 3), 0.5)
    for Index: number, X: number in {0.09, 0.2, 0.31, 0.9} do
        local Height: number = 0.34 + Index % 2 * 0.1
        Paint.Box(Glass, X, 0.78 - Height / 4, 0.012, Height, Color3.fromRGB(30, 46, 66), 3)
        for Row = 1, 3 do
            local Width: number = 0.02 + Row * 0.018
            Paint.Round(
                Paint.Box(Glass, X, 0.78 - Height * (0.86 - Row * 0.2), Width, 0.07, Color3.fromRGB(34, 60, 74), 3),
                0.5
            )
        end
    end

    Paint.Box(Glass, 0.6, 0.76, 0.13, 0.16, Color3.fromRGB(70, 42, 30), 4)
    Paint.Round(Paint.Box(Glass, 0.6, 0.68, 0.17, 0.07, Color3.fromRGB(232, 240, 252), 4), 0.5)
    Paint.Box(Glass, 0.6, 0.77, 0.035, 0.07, Color3.fromRGB(255, 196, 96), 5)

    return Glass
end

local function AddFrame(Glass: Frame): ()
    Paint.Box(Glass, 0.5, 0.5, 0.014, 1, Wood, 8)
    Paint.Box(Glass, 0.5, 0.5, 1, 0.028, Wood, 8)

    local Border: UIStroke = Instance.new("UIStroke")
    Border.Color = Wood
    Border.Thickness = 9
    Border.LineJoinMode = Enum.LineJoinMode.Miter
    Border.Parent = Glass
end

local function AddMark(Curtain: Instance): ()
    local Camera: Camera? = workspace.CurrentCamera
    local Height: number = Camera and Camera.ViewportSize.Y or 720
    local Gap: number = Height * MarkGap
    local Logo: Frame =
        Mark.New(Curtain, Height * MarkShare / Mark.Size.Y, Cream:Lerp(Wood, 0.45), Mark.Amber:Lerp(Wood, 0.3))
    Logo.AnchorPoint = Vector2.new(1, 1)
    Logo.Position = UDim2.new(1, -Gap, 1, -Gap)
end

local function AddBulbs(Card: Frame): {Frame}
    local Bulbs: {Frame} = {}
    for Index = 1, BulbCount do
        local Share: number = (Index - 0.5) / BulbCount
        local Hang: number = 1 - (Share * 2 - 1) ^ 2
        Bulbs[Index] = Paint.Dot(Card, 0.03 + Share * 0.94, 0.715 + Hang * 0.045, 0.03, Unlit, 9)
    end

    return Bulbs
end

local function AddSnow(Glass: Frame): RBXScriptConnection?
    if GuiService.ReducedMotionEnabled then
        return nil
    end

    local Dice: Random, Flakes: {Flake} = Random.new(3), {}
    for Index = 1, FlakeCount do
        local Depth: number = Dice:NextNumber(0.4, 1)
        local Object: Frame = Paint.Dot(Glass, 0, 0, 0.022 * Depth, Color3.new(1, 1, 1), 6)
        Object.BackgroundTransparency = 0.7 - Depth * 0.6
        Flakes[Index] = {Object = Object, X = Dice:NextNumber(), Phase = Dice:NextNumber(), Speed = Depth * 0.16}
    end

    return RunService.PreRender:Connect(function()
        local Time: number = os.clock()
        for _, v: Flake in Flakes do
            local Sway: number = math.sin(Time * 0.8 + v.Phase * 40) * 0.015
            v.Object.Position = UDim2.fromScale(v.X + Sway, (v.Phase + Time * v.Speed) % 1.1 - 0.05)
        end
    end)
end

function Screen.New(Parent: Instance): Screen
    local Gui: ScreenGui = Instance.new("ScreenGui")
    Gui.Name = "Loading"
    Gui.DisplayOrder = 1000
    Gui.IgnoreGuiInset = true
    Gui.ScreenInsets = Enum.ScreenInsets.None
    Gui.ResetOnSpawn = false

    local Curtain: CanvasGroup = Instance.new("CanvasGroup")
    Curtain.Size = UDim2.fromScale(1, 1)
    Curtain.BackgroundColor3 = Color3.new(1, 1, 1)
    Curtain.BorderSizePixel = 0
    Curtain.Parent = Gui
    Paint.Shade(Curtain, ColorSequence.new(Color3.fromRGB(46, 29, 20), Color3.fromRGB(20, 13, 11)))

    local Card: Frame = Paint.Box(Curtain, 0.5, 0.5, 0.62, 0.76, Color3.new(), 1)
    Card.BackgroundTransparency = 1
    local Ratio: UIAspectRatioConstraint = Instance.new("UIAspectRatioConstraint")
    Ratio.AspectRatio = 1.32
    Ratio.Parent = Card

    local Glass: Frame = AddWindow(Card)
    AddFrame(Glass)
    Paint.Text(Card, 0.86, 0.12, Cream, Title, "finalUNC")
    AddMark(Curtain)

    local Result: Screen = {
        Gui = Gui,
        Curtain = Curtain,
        Bulbs = AddBulbs(Card),
        Status = Paint.Text(Card, 0.965, 0.05, Color3.fromRGB(214, 172, 128), Small, ""),
        Snow = AddSnow(Glass),
        Closing = false
    }
    Gui.Parent = Parent

    return Result
end

function Screen.Show(Self: Screen, Share: number, Status: string): ()
    local Lit: number = math.round(math.clamp(Share, 0, 1) * #Self.Bulbs)
    for Index: number, v: Frame in Self.Bulbs do
        v.BackgroundColor3 = Index <= Lit and Glows[Index % #Glows + 1] or Unlit
    end

    Self.Status.Text = Status
end

function Screen.Close(Self: Screen): ()
    if Self.Closing then
        return
    end

    Self.Closing = true

    local Fade: Tween = TweenService:Create(Self.Curtain, TweenInfo.new(FadeTime), {GroupTransparency = 1})
    Fade:Play()
    Fade.Completed:Wait()
    if Self.Snow then
        Self.Snow:Disconnect()
    end

    Self.Gui:Destroy()
end

return Screen