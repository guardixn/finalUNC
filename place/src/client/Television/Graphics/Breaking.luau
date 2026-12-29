--!strict
local Kit = require(script.Parent.Parent.Kit)

export type Breaking = {
    Scene: Frame,
    Stripes: {Frame},
    Upper: Frame,
    Lower: Frame,
    Scale: UIScale,
    Headline: TextLabel
}

local StripeCount: number = 7
local UpperY: number = 216
local LowerY: number = 476
local LineHeight: number = 12

local Breaking = {}

local function AddStripes(Scene: Frame): {Frame}
    local Stripes: {Frame} = {}
    for Index = 1, StripeCount do
        Stripes[Index] = Kit.Make(Instance.new("Frame"), Scene, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(120, 1500),
            Rotation = 24,
            BackgroundColor3 = Color3.fromRGB(255, 90, 80),
            BackgroundTransparency = 0.82,
            ZIndex = 1
        })
    end

    return Stripes
end

local function AddTitle(Scene: Frame): UIScale
    local Group: Frame = Kit.Frame(Scene, Kit.Width / 2, 352, Kit.Width, 230, nil, 3)
    Group.AnchorPoint = Vector2.new(0.5, 0.5)

    local Big: TextLabel = Kit.Text(Group, 0, 0, Kit.Width, 230, 100, Kit.Fonts.Heavy, Kit.Colors.White, 1)
    Big.TextXAlignment = Enum.TextXAlignment.Center
    Big.Text = "BREAKING NEWS"
    Big.AnchorPoint = Vector2.new(0.5, 0.5)
    Big.Position = UDim2.fromScale(0.5, 0.5)
    Kit.Make(Instance.new("UIScale"), Big, {Scale = 1.44})

    return Kit.Make(Instance.new("UIScale"), Group, {Scale = 1})
end

function Breaking.New(Parent: Instance): Breaking
    local Scene: Frame = Kit.Frame(Parent, 0, 0, Kit.Width, Kit.Height, Kit.Colors.White, 5)
    Scene.Visible = false
    Kit.Shade(Scene, Color3.fromRGB(196, 24, 38), Color3.fromRGB(74, 6, 18), 70)

    local Stripes: {Frame} = AddStripes(Scene)
    local Headline: TextLabel = Kit.Text(Scene, 0, 530, Kit.Width, 110, 84, Kit.Fonts.Narrow, Kit.Colors.Amber, 3)
    Headline.TextXAlignment = Enum.TextXAlignment.Center

    return {
        Scene = Scene,
        Stripes = Stripes,
        Upper = Kit.Frame(Scene, 0, UpperY, Kit.Width, LineHeight, Kit.Colors.White, 2),
        Lower = Kit.Frame(Scene, 0, LowerY, Kit.Width, LineHeight, Kit.Colors.White, 2),
        Scale = AddTitle(Scene),
        Headline = Headline
    }
end

function Breaking.Draw(Self: Breaking, Shown: boolean, Elapsed: number, Title: string): ()
    if not Kit.Show(Self.Scene, Shown) then
        return
    end

    for Index: number, v: Frame in Self.Stripes do
        v.Position = UDim2.fromOffset((Index * 280 + Elapsed * 260) % 1960 - 260, Kit.Height / 2)
    end

    local Width: number = Kit.Width * Kit.Rise((Elapsed - 0.4) / 0.6)
    Self.Upper.Size, Self.Lower.Size = UDim2.fromOffset(Width, LineHeight), UDim2.fromOffset(Width, LineHeight)
    Self.Lower.Position = UDim2.fromOffset(Kit.Width - Width, LowerY)
    Self.Scale.Scale = 1 + (1 - Kit.Rise((Elapsed - 0.3) / 0.5)) * 1.4 + math.abs(math.sin(Elapsed * 3.4)) * 0.025
    Self.Headline.TextTransparency = 1 - Kit.Ease((Elapsed - 1.1) / 0.5)
    Kit.Write(Self.Headline, Title)
end

return Breaking