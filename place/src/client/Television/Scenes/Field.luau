--!strict
local Kit = require(script.Parent.Parent.Kit)
local Live = require(script.Parent.Parent.Live)
local Puppet = require(script.Parent.Parent.Puppet)
local Scenery = require(script.Parent.Parent.Scenery)
local Stage = require(script.Parent.Stage)

export type Field = {
    Stage: Stage.Stage,
    Back: Frame,
    FarSnow: Kit.Snowfall,
    NearSnow: Kit.Snowfall,
    Camera: Camera,
    Carl: Puppet.Puppet,
    Live: Live.Live
}

local Turn: CFrame = CFrame.Angles(0, -0.12, 0)

local Field = {}

function Field.New(Parent: Instance, Store: Instance): Field
    local Set: Stage.Stage = Stage.New(Parent, 1)
    local Back: Frame, FarSnow: Kit.Snowfall = Stage.Backdrop(Set.Frame, Store, 77, 4)
    local _, World: WorldModel, Camera: Camera = Scenery.View(
        Set.Frame,
        3,
        Color3.fromRGB(150, 152, 190),
        Color3.fromRGB(255, 214, 180),
        Vector3.new(0.7, -0.5, 0.8)
    )

    return {
        Stage = Set,
        Back = Back,
        FarSnow = FarSnow,
        NearSnow = Kit.Snowfall(Set.Frame, Kit.Width, Kit.Height, 26, 22, 4),
        Camera = Camera,
        Carl = Puppet.New("Carl", Store, World),
        Live = Live.New(Set.Frame, Store)
    }
end

function Field.Prepare(Self: Field, Event: string): ()
    Live.Prepare(Self.Live, Event)
end

function Field.DrawEvent(Self: Field, Event: string?, Elapsed: number, IsPlanned: boolean): ()
    Live.Show(Self.Live, Event, Elapsed, IsPlanned)
end

function Field.Draw(
    Self: Field,
    Shown: boolean,
    Rect: Stage.Rect,
    Side: number,
    Covered: number,
    Time: number,
    DeltaTime: number,
    Speech: Kit.Speech?
): ()
    if not Stage.Show(Self.Stage, Shown and Rect or nil) then
        return
    end

    local ShakeX: number, ShakeY: number = math.noise(Time * 0.8, 3) * 0.16, math.noise(Time * 0.7, 8) * 0.12
    Self.Back.Position = UDim2.fromScale(0.5 - Side * 0.03 - ShakeX * 0.05, 0.5 + ShakeY * 0.05)
    Scenery.Aim(Self.Camera, Vector3.new(Side * 1.7 + ShakeX, 0.55 + ShakeY, 0), 6.4, Side * 0.8, 0.4, Covered)
    Self.FarSnow(Time)
    Self.NearSnow(Time * 1.8 + 40)
    Puppet.Pose(Self.Carl, Turn, Time, DeltaTime, Speech and Speech.Speaker == "Carl" and Speech or nil, 0, 0)
end

return Field