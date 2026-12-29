--!strict
local Players: Players = game:GetService("Players")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService: TweenService = game:GetService("TweenService")

local Make = require(script.Parent.Parent.Core.Make)
local Stations = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stations"))

export type Dial = {
    Display: BasePart,
    Needle: BasePart
}

local Shades: number = 12
local Low: Color3 = Color3.fromRGB(78, 42, 16)
local High: Color3 = Color3.fromRGB(150, 84, 32)

local Colors: {Color3} = {}
local Dial = {}

for Index = 0, Shades do
    Colors[Index] = Low:Lerp(High, Index / Shades)
end

local function GetPlace(Target: Dial, Station: number): CFrame
    local Shift: number = 0.5 - Stations.List[Station].Dial

    return Target.Display.CFrame * CFrame.new(Shift * Target.Display.Size.X, 0, -0.045)
end

function Dial.New(Display: BasePart, Needle: BasePart, Station: number): Dial
    local Target: Dial = {Display = Display, Needle = Needle}
    local Gui: SurfaceGui = Make(Instance.new("SurfaceGui"), nil, {
        Name = "RadioDial",
        Adornee = Display,
        Face = Enum.NormalId.Front,
        SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
        CanvasSize = Vector2.new(520, 240),
        LightInfluence = 0,
        Brightness = 1,
        MaxDistance = 40,
        ResetOnSpawn = false
    })
    for Index: number, v: Stations.Station in Stations.List do
        Make(Instance.new("TextLabel"), Gui, {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(v.Dial, 0, 0, Index % 2 == 1 and 14 or 54),
            Size = UDim2.fromOffset(150, 48),
            BackgroundTransparency = 1,
            FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold),
            TextColor3 = Color3.fromRGB(26, 10, 4),
            TextSize = 44,
            Text = v.Number
        })
    end

    Gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
    Needle.CFrame = GetPlace(Target, Station)

    return Target
end

function Dial.Glow(Target: Dial, Bright: number): ()
    local Color: Color3 = Colors[math.round(math.clamp(Bright, 0, 1) * Shades)]
    if Target.Display.Color ~= Color then
        Target.Display.Color = Color
    end
end

function Dial.Turn(Target: Dial, Station: number, Length: number): ()
    local Info: TweenInfo = TweenInfo.new(Length, Enum.EasingStyle.Back)

    TweenService:Create(Target.Needle, Info, {CFrame = GetPlace(Target, Station)}):Play()
end

return Dial