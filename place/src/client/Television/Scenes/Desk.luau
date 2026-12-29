--!strict
local Kit = require(script.Parent.Parent.Kit)
local Puppet = require(script.Parent.Parent.Puppet)
local Scenery = require(script.Parent.Parent.Scenery)
local Stage = require(script.Parent.Stage)

type Shot = {
    Height: number,
    Side: number,
    Shift: number,
    Rise: number,
    Backdrop: number,
    Look: number
}
export type State = {
    Rect: Stage.Rect,
    Anchor: string,
    Camera: string,
    Push: number,
    Covered: number
}
export type Desk = {
    Stage: Stage.Stage,
    Back: Frame,
    Snow: Kit.Snowfall,
    Camera: Camera,
    Anchors: {[string]: Puppet.Puppet},
    Anchor: string
}

local EyeLevel: {[string]: number} = {Juniper = 1.25, Magnus = 1.5}
local Shots: {[string]: Shot} = {
    Wide = {Height = 9.4, Side = 2.4, Shift = 0, Rise = 0.5, Backdrop = 1.2, Look = 0},
    Insert = {Height = 7.1, Side = -1.6, Shift = -3.1, Rise = 0.3, Backdrop = 1.45, Look = 0.24},
    Medium = {Height = 6.2, Side = 1.2, Shift = 0.3, Rise = 0.3, Backdrop = 1.5, Look = 0},
    Close = {Height = 4.7, Side = -0.8, Shift = -0.2, Rise = 0.2, Backdrop = 1.75, Look = 0}
}

local Desk = {}

function Desk.New(Parent: Instance, Store: Instance): Desk
    local Set: Stage.Stage = Stage.New(Parent, 1)
    local Back: Frame, Snow: Kit.Snowfall = Stage.Backdrop(Set.Frame, Store, 21, 0)
    local _, World: WorldModel, Camera: Camera = Scenery.View(
        Set.Frame,
        3,
        Color3.fromRGB(136, 146, 162),
        Color3.fromRGB(226, 214, 200),
        Vector3.new(0.45, -0.55, 0.9)
    )
    Scenery.Studio(World, Store)

    local Anchors: {[string]: Puppet.Puppet} = {
        Juniper = Puppet.New("Juniper", Store, World),
        Magnus = Puppet.New("Magnus", Store, World)
    }
    Puppet.Hide(Anchors.Magnus)

    return {
        Stage = Set,
        Back = Back,
        Snow = Snow,
        Camera = Camera,
        Anchors = Anchors,
        Anchor = "Juniper"
    }
end

function Desk.Draw(
    Self: Desk,
    Shown: boolean,
    State: State,
    Time: number,
    DeltaTime: number,
    Speech: Kit.Speech?
): ()
    if not Stage.Show(Self.Stage, Shown and State.Rect or nil) then
        return
    end

    if Self.Anchor ~= State.Anchor then
        Puppet.Hide(Self.Anchors[Self.Anchor])
        Self.Anchor = State.Anchor
    end

    local Shot: Shot = Shots[State.Camera]
    if Self.Back.Size.X.Scale ~= Shot.Backdrop then
        Self.Back.Size = UDim2.fromScale(Shot.Backdrop, Shot.Backdrop)
    end

    Self.Back.Position = UDim2.fromScale(0.5 - Shot.Shift * 0.02 + State.Push * 0.006, 0.5)
    Scenery.Aim(
        Self.Camera,
        Vector3.new(Shot.Shift, EyeLevel[State.Anchor], 0),
        Shot.Height * (1 - State.Push * 0.07),
        Shot.Side,
        Shot.Rise,
        State.Covered
    )
    Self.Snow(Time)

    local Words: Kit.Speech? = Speech and Speech.Speaker == State.Anchor and Speech or nil
    Puppet.Pose(Self.Anchors[State.Anchor], CFrame.identity, Time, DeltaTime, Words, Shot.Look, 0)
end

return Desk