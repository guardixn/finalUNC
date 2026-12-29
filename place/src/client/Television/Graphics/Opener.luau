--!strict
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Parent.Kit)
local News = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("News"))
local Sets = require(script.Parent.Parent.Sets)

export type Opener = {
    Scene: Frame,
    Shade: UIGradient,
    Bands: {Frame},
    Signs: {TextLabel},
    Plate: Frame,
    PlateScale: UIScale,
    Name: TextLabel,
    NameScale: UIScale,
    Line: Frame,
    Slogan: TextLabel,
    Show: string
}

local BandCount: number = 5
local SignCount: number = 10
local WidestName: number = 1180
local WeatherAccent: Color3, WeatherDark: Color3 = Color3.fromRGB(60, 130, 200), Color3.fromRGB(14, 40, 92)
local Signs: {[string]: string} = {
    Facts = "?",
    Tech = "01",
    Sports = "!",
    Lost = "...",
    Letters = "&",
    Kitchen = "%",
    Mystery = "?",
    Guests = '"',
    Weather = "*"
}

local Opener = {}

local function AddBands(Scene: Frame): { Frame }
    local Bands: { Frame } = {}
    for Index = 1, BandCount do
        Bands[Index] = Kit.Make(Instance.new("Frame"), Scene, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(2400, 70 + Index * 26),
            Rotation = -14,
            BackgroundTransparency = 0.62,
            ZIndex = 1
        })
    end

    return Bands
end

local function AddSigns(Scene: Frame): { TextLabel }
    local List: { TextLabel } = {}
    for Index = 1, SignCount do
        local Sign: TextLabel = Kit.Text(Scene, 0, 0, 200, 200, 100, Kit.Fonts.Heavy, Kit.Colors.White, 2)
        Sign.AnchorPoint = Vector2.new(0.5, 0.5)
        Sign.TextXAlignment = Enum.TextXAlignment.Center
        Sign.TextTransparency = 0.84
        Kit.Make(Instance.new("UIScale"), Sign, { Scale = 0.8 + Index % 3 * 0.7 })
        List[Index] = Sign
    end

    return List
end

function Opener.New(Parent: Instance): Opener
    local Scene: Frame = Kit.Frame(Parent, 0, 0, Kit.Width, Kit.Height, Kit.Colors.White, 5)
    Scene.ClipsDescendants = true
    Scene.Visible = false

    local Plate: Frame = Kit.Frame(Scene, Kit.Width / 2, 370, WidestName + 120, 210, Kit.Colors.Night, 4)
    Plate.AnchorPoint = Vector2.new(0.5, 0.5)
    Kit.Round(Plate, 26)
    local Name: TextLabel = Kit.Text(Plate, 0, 0, WidestName, 190, 100, Kit.Fonts.Heavy, Kit.Colors.White, 2)
    Name.AnchorPoint = Vector2.new(0.5, 0.5)
    Name.Position = UDim2.fromScale(0.5, 0.5)
    Name.TextXAlignment = Enum.TextXAlignment.Center

    local Slogan: TextLabel = Kit.Text(Scene, 0, 530, Kit.Width, 80, 58, Kit.Fonts.Body, Kit.Colors.White, 4)
    Slogan.TextXAlignment = Enum.TextXAlignment.Center
    local Channel: TextLabel = Kit.Pill(Scene, Kit.Width / 2, 226, 62, 44, Kit.Colors.White, Kit.Colors.Navy, 4)
    Channel.AnchorPoint = Vector2.new(0.5, 0)
    Channel.Text = "SNOWFALL TV"

    return {
        Scene = Scene,
        Shade = Kit.Shade(Scene, Kit.Colors.White, Kit.Colors.White, 70),
        Bands = AddBands(Scene),
        Signs = AddSigns(Scene),
        Plate = Plate,
        PlateScale = Kit.Make(Instance.new("UIScale"), Plate, { Scale = 1 }),
        Name = Name,
        NameScale = Kit.Make(Instance.new("UIScale"), Name, { Scale = 1 }),
        Line = Kit.Frame(Plate, 60, 184, 0, 8, Kit.Colors.Amber, 3),
        Slogan = Slogan,
        Show = ""
    }
end

local function Change(Self: Opener, Name: string): ()
    local Show: News.Show, Look: Sets.Look? = News.Shows[Name], Sets[Name]
    local Accent: Color3, Dark: Color3 = Look and Look.Accent or WeatherAccent, Look and Look.Dark or WeatherDark
    Self.Show = Name
    Self.Shade.Color = ColorSequence.new(Accent:Lerp(Kit.Colors.White, 0.08), Dark)
    Self.Plate.BackgroundColor3 = Dark:Lerp(Kit.Colors.Night, 0.4)
    Self.Line.BackgroundColor3 = Accent:Lerp(Kit.Colors.White, 0.35)
    Self.Name.Text = Show.Name
    Self.NameScale.Scale = math.min(WidestName / math.max(#Show.Name * 68, 1), 1.5)
    Self.Slogan.Text = Show.Slogan
    for Index: number, v: Frame in Self.Bands do
        v.BackgroundColor3 = Index % 2 == 0 and Kit.Colors.White:Lerp(Accent, 0.4) or Dark
    end

    for _, v: TextLabel in Self.Signs do
        v.Text = Signs[Name] or "*"
    end
end

function Opener.Draw(Self: Opener, Shown: boolean, Name: string, Elapsed: number, Length: number): ()
    if not Kit.Show(Self.Scene, Shown) then
        return
    end

    if Self.Show ~= Name then
        Change(Self, Name)
    end

    for Index: number, v: Frame in Self.Bands do
        local Side: number = Index % 2 * 2 - 1
        local Come: number = 1 - Kit.Rise((Elapsed - 0.1 * Index) / 0.9)
        v.Position = UDim2.fromOffset(Kit.Width / 2 + Side * (Come * 2400 + Elapsed * 16), Index * 150 - 40)
    end

    for Index: number, v: TextLabel in Self.Signs do
        local Y: number = (Index * 0.37 - Elapsed * 0.07) % 1.3 - 0.15
        v.Position = UDim2.fromOffset((Index * 0.618 % 1) * Kit.Width, Y * Kit.Height)
        v.Rotation = math.sin(Elapsed * 0.8 + Index) * 14
    end

    local Leave: number = Kit.Ease((Elapsed - Length + 0.7) / 0.6)
    Self.PlateScale.Scale = math.max(Kit.Pop((Elapsed - 0.35) / 0.6), 0.01) * (1 + Leave * 0.2)
    Self.Line.Size = UDim2.fromOffset(WidestName * Kit.Ease((Elapsed - 0.9) / 0.8), 8)
    Self.Slogan.TextTransparency = 1 - Kit.Ease((Elapsed - 1.3) / 0.5)
end

return Opener