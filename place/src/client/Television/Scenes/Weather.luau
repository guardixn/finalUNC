--!strict
local Chips = require(script.Parent.Chips)
local Clouds = require(script.Parent.Parent.Clouds)
local Kit = require(script.Parent.Parent.Kit)
local Puppet = require(script.Parent.Parent.Puppet)
local Scenery = require(script.Parent.Parent.Scenery)
local Stage = require(script.Parent.Stage)

export type Weather = {
    Stage: Stage.Stage,
    Snow: Kit.Snowfall,
    Clouds: (Time: number) -> (),
    Pip: Puppet.Puppet,
    Chips: Chips.Chips
}

local Turn: CFrame = CFrame.Angles(0, 0.3, 0)

local Weather = {}

local function AddMap(Parent: Instance, Store: Instance): (Time: number) -> ()
    local Window: ViewportFrame, World: WorldModel, Camera: Camera = Scenery.View(
        Parent,
        3,
        Color3.fromRGB(150, 156, 184),
        Color3.fromRGB(255, 238, 220),
        Vector3.new(0.5, -0.8, 0.4)
    )
    Window.Position = UDim2.fromOffset(420, 40)
    Window.Size = UDim2.fromOffset(1020, 580)
    Scenery.Prop(World, Store, "Map", CFrame.identity, 1.75)
    Camera.CFrame = CFrame.lookAt(Vector3.new(0, 12, -17.5), Vector3.new(0.2, 0.1, 0))

    return Clouds.New(World)
end

function Weather.New(Parent: Instance, Store: Instance): Weather
    local Set: Stage.Stage = Stage.New(Parent, 1)
    Set.Frame.BackgroundColor3 = Kit.Colors.White
    Kit.Shade(Set.Frame, Color3.fromRGB(14, 40, 92), Color3.fromRGB(74, 130, 190), 90)
    Kit.Glow(Set.Frame, 960, 300, 620, Kit.Colors.Ice, 0.4, 1)

    local Snow: Kit.Snowfall = Kit.Snowfall(Set.Frame, Kit.Width, Kit.Height, 26, 9, 2)
    local MoveClouds: (Time: number) -> () = AddMap(Set.Frame, Store)
    local _, World: WorldModel, Camera: Camera = Scenery.View(
        Set.Frame,
        5,
        Color3.fromRGB(150, 150, 172),
        Color3.fromRGB(255, 226, 200),
        Vector3.new(0.4, -0.5, 0.9)
    )
    Scenery.Aim(Camera, Vector3.new(-4.1, 0.1, 0), 9.6, -1.4, 0.5, 1)

    return {
        Stage = Set,
        Snow = Snow,
        Clouds = MoveClouds,
        Pip = Puppet.New("Pip", Store, World),
        Chips = Chips.New(Set.Frame)
    }
end

function Weather.Draw(
    Self: Weather,
    Shown: boolean,
    Index: number,
    Elapsed: number,
    Time: number,
    DeltaTime: number,
    Speech: Kit.Speech?
): ()
    if not Stage.Show(Self.Stage, Shown and Stage.Whole or nil) then
        return
    end

    Self.Snow(Time)
    Self.Clouds(Time)
    Chips.Draw(Self.Chips, Index, Elapsed)
    Puppet.Pose(Self.Pip, Turn, Time, DeltaTime, Speech, 0, math.noise(Time * 0.3, 5) > -0.1 and 1 or 0)
end

return Weather