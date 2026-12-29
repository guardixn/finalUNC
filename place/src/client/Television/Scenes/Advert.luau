--!strict
local News = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("News"))

local Kit = require(script.Parent.Parent.Kit)
local Props = require(script.Parent.Parent.Props)
local Scenery = require(script.Parent.Parent.Scenery)
local Stage = require(script.Parent.Stage)

type Texts = {
    Product: TextLabel,
    Slogan: TextLabel,
    Badge: Frame,
    Price: TextLabel,
    Words: TextLabel
}
export type Advert = {
    Stage: Stage.Stage,
    Shade: UIGradient,
    Rays: {Frame},
    Texts: Texts,
    Props: Props.Props
}

local RayCount: number = 9
local Center: Vector2 = Vector2.new(400, 330)

local Advert = {}

local function AddRays(Parent: Instance): {Frame}
    local Rays: {Frame} = {}
    for Index = 1, RayCount do
        Rays[Index] = Kit.Make(Instance.new("Frame"), Parent, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(Center.X, Center.Y),
            Size = UDim2.fromOffset(112, 2600),
            BackgroundColor3 = Kit.Colors.White,
            BackgroundTransparency = 0.86,
            ZIndex = 1
        })
    end

    return Rays
end

local function AddWorld(Parent: Instance): WorldModel
    local Window: ViewportFrame, World: WorldModel, Camera: Camera = Scenery.View(
        Parent,
        3,
        Color3.fromRGB(160, 156, 166),
        Color3.fromRGB(255, 236, 214),
        Vector3.new(0.5, -0.7, 0.7)
    )
    Window.Position = UDim2.fromOffset(40, 20)
    Window.Size = UDim2.fromOffset(720, 620)
    Scenery.Aim(Camera, Vector3.zero, 5.6, 0, 1.4, 0)

    return World
end

local function AddTexts(Parent: Instance): Texts
    local Label: Frame = Kit.Frame(Parent, 40, 34, 158, 56, Kit.Colors.Night, 5)
    Kit.Round(Label, 10)
    local Name: TextLabel = Kit.Text(Label, 0, 0, 158, 56, 40, Kit.Fonts.Narrow, Kit.Colors.White, 1)
    Name.TextXAlignment = Enum.TextXAlignment.Center
    Name.Text = "ADVERT"

    local Product: TextLabel = Kit.Text(Parent, 770, 70, 640, 250, 100, Kit.Fonts.Heavy, Kit.Colors.White, 5)
    Product.TextWrapped = true
    Product.LineHeight = 0.9
    Product.TextYAlignment = Enum.TextYAlignment.Bottom
    Kit.Make(Instance.new("UIStroke"), Product, {Color = Kit.Colors.Night, Thickness = 5, Transparency = 0.2})

    local Slogan: TextLabel = Kit.Text(Parent, 774, 336, 620, 120, 52, Kit.Fonts.Body, Kit.Colors.White, 5)
    Slogan.TextWrapped = true
    Slogan.TextYAlignment = Enum.TextYAlignment.Top

    local Badge: Frame = Kit.Frame(Parent, 1080, 548, 600, 92, Kit.Colors.Amber, 6)
    Badge.AnchorPoint = Vector2.new(0.5, 0.5)
    Kit.Round(Badge, 20)
    local Price: TextLabel = Kit.Text(Badge, 0, 0, 600, 92, 54, Kit.Fonts.Narrow, Kit.Colors.Night, 1)
    Price.TextXAlignment = Enum.TextXAlignment.Center

    local Caption: Frame = Kit.Frame(Parent, 0, 672, Kit.Width, 128, Kit.Colors.Night, 7)
    Caption.BackgroundTransparency = 0.1
    local Words: TextLabel = Kit.Text(Caption, 60, 0, Kit.Width - 120, 128, 48, Kit.Fonts.Body, Kit.Colors.White, 1)
    Words.TextWrapped = true
    Words.TextXAlignment = Enum.TextXAlignment.Center

    return {Product = Product, Slogan = Slogan, Badge = Badge, Price = Price, Words = Words}
end

function Advert.New(Parent: Instance, Store: Instance): Advert
    local Set: Stage.Stage = Stage.New(Parent, 1)
    Set.Frame.BackgroundColor3 = Kit.Colors.White

    local Shade: UIGradient = Kit.Shade(Set.Frame, Kit.Colors.White, Kit.Colors.White, 60)
    local Rays: {Frame} = AddRays(Set.Frame)
    Kit.Glow(Set.Frame, Center.X, Center.Y, 380, Kit.Colors.White, 0.9, 2)

    return {
        Stage = Set,
        Shade = Shade,
        Rays = Rays,
        Props = Props.New(Store, AddWorld(Set.Frame)),
        Texts = AddTexts(Set.Frame)
    }
end

local function Change(Self: Advert, Next: News.Advert): ()
    Self.Shade.Color =
        ColorSequence.new(Next.Tint:Lerp(Kit.Colors.White, 0.18), Next.Tint:Lerp(Kit.Colors.Night, 0.35))
    Self.Texts.Product.Text = Next.Product
    Self.Texts.Slogan.Text = Next.Slogan
    Self.Texts.Price.Text = Next.Price
end

function Advert.Draw(
    Self: Advert,
    Next: News.Advert?,
    Elapsed: number,
    Subtitle: string,
    Time: number
): ()
    if not Stage.Show(Self.Stage, Next and Stage.Whole or nil) or not Next then
        return
    end

    if Props.Show(Self.Props, Next.Picture) then
        Change(Self, Next)
    end

    for Index: number, v: Frame in Self.Rays do
        v.Rotation = Index * 20 + Time * 12
    end

    local Texts: Texts, Rise: number = Self.Texts, (1 - Kit.Pop(Elapsed / 0.7)) * -5
    if Self.Props.Current then
        Self.Props.Current.Model:PivotTo(CFrame.new(0, Rise + math.sin(Time * 2) * 0.1, 0) * CFrame.Angles(0, Time * 1.1, 0))
    end

    Texts.Product.Position = UDim2.fromOffset(770 + (1 - Kit.Rise((Elapsed - 0.5) / 0.5)) * 800, 70)
    Texts.Slogan.TextTransparency = 1 - Kit.Ease((Elapsed - 1.3) / 0.5)
    Texts.Badge.Rotation = -4 + math.sin(Time * 3) * 2.5
    Texts.Badge.Position = UDim2.fromOffset(1080, 548 + (1 - Kit.Pop((Elapsed - 2.4) / 0.5)) * 400)
    Kit.Write(Texts.Words, Subtitle)
end

return Advert