--!strict
local Kit = require(script.Parent.Parent.Kit)
local Rig = require(script.Parent.Parent.Rig)
local Scenery = require(script.Parent.Parent.Scenery)

export type Path = (Elapsed: number) -> CFrame
export type Actor = {
    Prop: string,
    Scale: number,
    Path: Path
}
export type Play = {
    Moon: boolean?,
    Actors: {Actor}
}

local Moon: Color3 = Color3.fromRGB(244, 240, 220)
local Actors = {}

function Actors.New(Layer: Frame, Store: Instance, Play: Play): (Elapsed: number) -> ()
    if Play.Moon then
        Kit.Glow(Layer, 960, 190, 260, Moon, 0.5, 1)
        Kit.Disc(Layer, 230, Moon, 0, 1).Position = UDim2.fromOffset(845, 75)
    end

    local _, World: WorldModel, Camera: Camera = Scenery.View(
        Layer,
        2,
        Color3.fromRGB(140, 142, 176),
        Color3.fromRGB(255, 220, 186),
        Vector3.new(0.6, -0.6, 0.8)
    )
    Scenery.Aim(Camera, Vector3.zero, 10, 0, 0.4, 0)

    local Models: {Model} = {}
    for Index: number, v: Actor in Play.Actors do
        local Object: Model = Scenery.Prop(nil, Store, v.Prop, CFrame.identity, v.Scale)
        Rig.Add(Object)
        Object:PivotTo(Rig.Away)
        Object.Parent = World
        Models[Index] = Object
    end

    return function(Elapsed: number)
        for Index: number, v: Model in Models do
            v:PivotTo(Play.Actors[Index].Path(Elapsed))
        end
    end
end

return Actors