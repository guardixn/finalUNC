--!strict
local Kit = require(script.Parent.Parent.Kit)

export type Intro = {
    Scene: Frame,
    Beams: {Frame},
    Big: Frame,
    Small: Frame,
    Snow: Kit.Snowfall,
    Letters: {TextLabel},
    Box: Frame,
    BoxScale: UIScale,
    Slogan: TextLabel
}

local Title: string = "SNOWFALL"
local Center: number = Kit.Width / 2
local Middle: number = 330
local BeamCount: number = 6

local Intro = {}

local function AddBeams(Scene: Frame): {Frame}
    local Beams: {Frame} = {}
    for Index = 1, BeamCount do
        local Beam: Frame = Kit.Make(Instance.new("Frame"), Scene, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromOffset(Center, Middle),
            Size = UDim2.fromOffset(26 + Index % 3 * 30, 2200),
            BackgroundColor3 = Kit.Colors.Ice,
            ZIndex = 1
        })
        Kit.Make(Instance.new("UIGradient"), Beam, {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.5, 0.72),
                NumberSequenceKeypoint.new(1, 1)
            })
        })
        Beams[Index] = Beam
    end

    return Beams
end

local function AddLetters(Scene: Frame): {TextLabel}
    local Letters: {TextLabel} = {}
    for Index = 1, #Title do
        local Letter: TextLabel = Kit.Text(Scene, 0, 0, 160, 200, 100, Kit.Fonts.Heavy, Kit.Colors.White, 5)
        Letter.AnchorPoint = Vector2.new(0.5, 0.5)
        Letter.TextXAlignment = Enum.TextXAlignment.Center
        Letter.Text = string.sub(Title, Index, Index)
        Kit.Make(Instance.new("UIScale"), Letter, {Scale = 1.95})
        Kit.Make(Instance.new("UIStroke"), Letter, {Color = Kit.Colors.Night, Thickness = 5})
        Letters[Index] = Letter
    end

    return Letters
end

local function AddBox(Scene: Frame): (Frame, UIScale)
    local Box: Frame = Kit.Frame(Scene, Center, 560, 470, 130, Kit.Colors.Red, 6)
    Box.AnchorPoint = Vector2.new(0.5, 0.5)
    local News: TextLabel = Kit.Text(Box, 0, 0, 470, 130, 100, Kit.Fonts.Heavy, Kit.Colors.White, 1)
    News.TextXAlignment = Enum.TextXAlignment.Center
    News.Text = "NEWS"

    return Box, Kit.Make(Instance.new("UIScale"), Box, {Scale = 1})
end

function Intro.New(Parent: Instance): Intro
    local Scene: Frame = Kit.Frame(Parent, 0, 0, Kit.Width, Kit.Height, Kit.Colors.White, 5)
    Scene.Visible = false
    Kit.Shade(Scene, Color3.fromRGB(8, 18, 48), Color3.fromRGB(34, 92, 168), 60)
    Kit.Glow(Scene, Center, Middle, 640, Color3.fromRGB(110, 180, 255), 0.42, 1)

    local Beams: {Frame} = AddBeams(Scene)
    local Big: Frame = Kit.Flake(Scene, Center, Middle, 600, Color3.fromRGB(126, 190, 244), 2)
    local Small: Frame = Kit.Flake(Scene, Center, Middle, 250, Kit.Colors.White, 3)
    local Snow: Kit.Snowfall = Kit.Snowfall(Scene, Kit.Width, Kit.Height, 40, 16, 3)
    local Letters: {TextLabel} = AddLetters(Scene)
    local Box: Frame, BoxScale: UIScale = AddBox(Scene)
    local Slogan: TextLabel = Kit.Text(Scene, 0, 660, Kit.Width, 70, 50, Kit.Fonts.Body, Kit.Colors.Ice, 6)
    Slogan.TextXAlignment = Enum.TextXAlignment.Center
    Slogan.Text = "24 hours of snow. Every hour."

    return {
        Scene = Scene,
        Beams = Beams,
        Big = Big,
        Small = Small,
        Snow = Snow,
        Letters = Letters,
        Box = Box,
        BoxScale = BoxScale,
        Slogan = Slogan
    }
end

function Intro.Draw(Self: Intro, Shown: boolean, Elapsed: number): ()
    if not Kit.Show(Self.Scene, Shown) then
        return
    end

    Self.Snow(Elapsed * 2.4 + 9)
    for Index: number, v: Frame in Self.Beams do
        v.Rotation = Index * 31 + Elapsed * (Index % 2 * 2 - 1) * 9
    end

    Self.Big.Rotation = Elapsed * 16 + (1 - Kit.Rise(Elapsed / 1.6)) * 200
    Self.Small.Rotation = -Elapsed * 26
    Kit.Show(Self.Small, Elapsed > 0.5 and Elapsed < 2.1)
    for Index: number, v: TextLabel in Self.Letters do
        local Alpha: number = (Elapsed - 1.5 - Index * 0.09) / 0.45
        if Kit.Show(v, Alpha > 0) then
            local Drop: number = Kit.Pop(Alpha)
            v.Position = UDim2.fromOffset(Center + (Index - (#Title + 1) / 2) * 146, 170 + Drop * 200)
            v.Rotation = (1 - math.clamp(Drop, 0, 1)) * -40
        end
    end

    local Slam: number = (Elapsed - 2.9) / 0.35
    Kit.Show(Self.Box, Slam > 0)
    Self.BoxScale.Scale = 1 + (1 - Kit.Ease(Slam)) * 1.6
    Self.Slogan.TextTransparency = 1 - Kit.Ease((Elapsed - 3.6) / 0.8)
end

return Intro