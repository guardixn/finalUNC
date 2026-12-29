--!strict
local Kit = require(script.Parent.Parent.Kit)
local Scenery = require(script.Parent.Parent.Scenery)

export type Animate = (Time: number) -> ()
export type Look = {
    Accent: Color3,
    Dark: Color3,
    Eye: number,
    Zoom: number,
    Lift: number,
    Paint: (Back: Frame) -> Animate?,
    Furnish: (Room: Instance, Store: Instance) -> ()
}
export type Shape = {
    X: number,
    Y: number,
    Width: number,
    Height: number,
    Round: number,
    Color: Color3
}

local Parts = {}

function Parts.Wall(Back: Instance, From: Color3, To: Color3): Frame
    local Wall: Frame = Kit.Frame(Back, 0, 0, Kit.Width, Kit.Height, Kit.Colors.White, 1)
    Kit.Shade(Wall, From, To, 90)

    return Wall
end

function Parts.Round(Parent: Instance, Shape: Shape, Layer: number?): Frame
    local Object: Frame = Kit.Frame(Parent, Shape.X, Shape.Y, Shape.Width, Shape.Height, Shape.Color, Layer)
    if Shape.Round > 0 then
        Kit.Round(Object, Shape.Round)
    end

    return Object
end

function Parts.Draw(Parent: Instance, X: number, Y: number, Shapes: {Shape}, Layer: number?): Frame
    local Group: Frame = Kit.Frame(Parent, X, Y, 0, 0, nil, Layer)
    for _, v: Shape in Shapes do
        Parts.Round(Group, v)
    end

    return Group
end

function Parts.Counter(Room: Instance, Top: Color3, Front: Color3, Trim: Color3): ()
    Scenery.Block(Room, Vector3.new(11, 0.26, 2.7), CFrame.new(0, -1.42, -2.3), Top, Enum.Material.Wood)
    Scenery.Block(Room, Vector3.new(10.6, 3.2, 0.3), CFrame.new(0, -3.1, -3.3), Front)
    Scenery.Block(Room, Vector3.new(10.6, 0.16, 0.06), CFrame.new(0, -1.86, -3.48), Trim)
    for X = -4.4, 4.4, 2.2 do
        Scenery.Block(Room, Vector3.new(0.1, 2.6, 0.06), CFrame.new(X, -3.3, -3.47), Front:Lerp(Color3.new(), 0.3))
    end
end

return Parts