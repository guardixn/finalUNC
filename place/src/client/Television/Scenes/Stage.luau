--!strict
local Kit = require(script.Parent.Parent.Kit)
local Scenery = require(script.Parent.Parent.Scenery)

export type Rect = {number}
export type Stage = {
    Frame: Frame,
    Rim: UIStroke
}

local Hidden: UDim2 = UDim2.fromOffset(Kit.Width * 3, 0)

local Stage = {Whole = {0, 0, Kit.Width, Kit.Height} :: Rect}

function Stage.New(Parent: Instance, Layer: number): Stage
    local Frame: Frame = Kit.Make(Instance.new("Frame"), Parent, {
        Size = UDim2.fromOffset(Kit.Width, Kit.Height),
        BackgroundColor3 = Kit.Colors.Night,
        Position = Hidden,
        ClipsDescendants = true,
        ZIndex = Layer
    })

    return {
        Frame = Frame,
        Rim = Kit.Make(Instance.new("UIStroke"), Frame, {Color = Kit.Colors.White, Thickness = 8, Enabled = false})
    }
end

function Stage.Show(Self: Stage, Rect: Rect?): boolean
    local Frame: Frame = Self.Frame
    if not Rect then
        if Frame.Position ~= Hidden then
            Frame.Position = Hidden
        end

        return false
    end

    if Frame.Position.X.Offset ~= Rect[1] or Frame.Size.X.Offset ~= Rect[3] or Frame.Size.Y.Offset ~= Rect[4] then
        Frame.Position = UDim2.fromOffset(Rect[1], Rect[2])
        Frame.Size = UDim2.fromOffset(Rect[3], Rect[4])
        Self.Rim.Enabled = Rect[3] < Kit.Width
    end

    return true
end

function Stage.Backdrop(Parent: Instance, Store: Instance, Seed: number, Close: number): (Frame, Kit.Snowfall)
    local Back: Frame = Kit.Make(Instance.new("Frame"), Parent, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(1.2, 1.2),
        BackgroundTransparency = 1,
        ZIndex = 1
    })
    Scenery.Sky(Back, 1)
    local _, World: WorldModel, Camera: Camera =
        Scenery.View(Back, 2, Color3.fromRGB(116, 122, 176), Color3.fromRGB(210, 190, 214), Vector3.new(0.6, -0.5, 0.6))
    Scenery.Village(World, Camera, Store, Seed, Close)

    return Back, Kit.Snowfall(Parent, Kit.Width, Kit.Height, 34, 11, 2)
end

return Stage