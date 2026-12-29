--!strict
local Kit = require(script.Parent.Parent.Kit)
local Props = require(script.Parent.Parent.Props)
local Scenery = require(script.Parent.Parent.Scenery)
local Stage = require(script.Parent.Stage)

export type Picture = {
    Stage: Stage.Stage,
    Shade: UIGradient,
    Snow: Kit.Snowfall,
    Camera: Camera,
    Base: Part,
    Props: Props.Props
}

local Picture = {}

function Picture.New(Parent: Instance, Store: Instance, Layer: number): Picture
    local Set: Stage.Stage = Stage.New(Parent, Layer)
    Set.Frame.BackgroundColor3 = Kit.Colors.White

    local Shade: UIGradient = Kit.Shade(Set.Frame, Kit.Colors.Blue, Kit.Colors.Navy, 90)
    local Glow: Frame = Kit.Glow(Set.Frame, 0, 0, 430, Kit.Colors.White, 0.5, 1)
    Glow.Position = UDim2.fromScale(0.5, 0.46)

    local _, World: WorldModel, Camera: Camera = Scenery.View(
        Set.Frame,
        3,
        Color3.fromRGB(146, 142, 160),
        Color3.fromRGB(255, 232, 206),
        Vector3.new(0.5, -0.7, 0.7)
    )

    return {
        Stage = Set,
        Shade = Shade,
        Snow = Kit.Snowfall(Set.Frame, Kit.Width, Kit.Height, 30, 15, 2),
        Camera = Camera,
        Base = Scenery.Podium(World, Store, Kit.Colors.White),
        Props = Props.New(Store, World)
    }
end

local function Paint(Self: Picture, Tint: Color3): ()
    Self.Base.Color = Tint
    Self.Shade.Color = ColorSequence.new(Tint:Lerp(Kit.Colors.White, 0.12), Tint:Lerp(Kit.Colors.Night, 0.68))
end

function Picture.Draw(
    Self: Picture,
    Shown: boolean,
    Name: string,
    Tint: Color3,
    Rect: Stage.Rect,
    Covered: number,
    Time: number
): ()
    if not Stage.Show(Self.Stage, Shown and Rect or nil) then
        return
    end

    if Props.Show(Self.Props, Name) then
        Paint(Self, Tint)
    end

    Self.Snow(Time)
    if Self.Props.Current then
        local Bounce: number = math.abs(math.sin(Time * 2.6)) * 0.09
        Self.Props.Current.Model:PivotTo(
            CFrame.new(0, Self.Props.Current.Tall / 2 - 2.05 + Bounce, 0)
                * CFrame.Angles(0, math.sin(Time * 0.45) * 0.55, math.sin(Time * 2.6) * 0.02)
        )
    end

    Scenery.Aim(
        Self.Camera,
        Vector3.new(0, -0.35 + Covered * 0.3, 0),
        6.7 + Covered * 2.1,
        math.sin(Time * 0.2) * 1.6,
        2.6,
        Covered
    )
end

return Picture