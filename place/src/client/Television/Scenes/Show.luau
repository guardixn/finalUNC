--!strict
local Kit = require(script.Parent.Parent.Kit)
local Puppet = require(script.Parent.Parent.Puppet)
local Rig = require(script.Parent.Parent.Rig)
local Scenery = require(script.Parent.Parent.Scenery)
local Sets = require(script.Parent.Parent.Sets)
local Stage = require(script.Parent.Stage)

type Shot = {
    Height: number,
    Shift: number,
    Side: number,
    Zoom: number,
    Look: number
}
type Room = {
    Back: Frame,
    Zoom: UIScale,
    Animate: Sets.Animate?,
    Model: Model?
}
export type State = {
    Name: string,
    Host: string,
    Guest: string?,
    View: string,
    Push: number
}
export type Show = {
    Stage: Stage.Stage,
    Store: Instance,
    World: WorldModel,
    Camera: Camera,
    Rooms: {[string]: Room},
    Puppets: {[string]: Puppet.Puppet},
    Name: string,
    Host: string,
    Guest: string?
}

local Hidden: UDim2 = UDim2.fromOffset(Kit.Width * 3, 0)
local Middle: UDim2 = UDim2.fromScale(0.5, 0.5)
local GuestPlace: CFrame = CFrame.new(-2.6, -0.05, -0.4) * CFrame.Angles(0, -0.2, 0)
local HostPlace: CFrame = CFrame.new(2.6, 0.7, -0.2) * CFrame.Angles(0, 0.22, 0)
local GuestLook: number = 0.26
local Views: {[string]: Shot} = {
    Host = {Height = 7.6, Shift = 0, Side = 1.6, Zoom = 1.04, Look = 0},
    Board = {Height = 7.7, Shift = -3.2, Side = -1.6, Zoom = 1.08, Look = 0.22},
    Near = {Height = 5.6, Shift = -0.1, Side = -0.9, Zoom = 1.2, Look = 0},
    Pair = {Height = 9.4, Shift = 0, Side = 1, Zoom = 1, Look = 0},
    Ask = {Height = 6.4, Shift = 2.4, Side = -0.8, Zoom = 1.14, Look = 0},
    Answer = {Height = 5.4, Shift = -2.6, Side = 0.8, Zoom = 1.16, Look = 0}
}

local Show = {}

function Show.New(Parent: Instance, Store: Instance): Show
    local Set: Stage.Stage = Stage.New(Parent, 1)
    local _, World: WorldModel, Camera: Camera = Scenery.View(
        Set.Frame,
        3,
        Color3.fromRGB(138, 138, 152),
        Color3.fromRGB(240, 222, 204),
        Vector3.new(0.45, -0.6, 0.85)
    )

    return {
        Stage = Set,
        Store = Store,
        World = World,
        Camera = Camera,
        Rooms = {},
        Puppets = {},
        Name = "",
        Host = "",
        Guest = nil
    }
end

local function AddRoom(Self: Show, Name: string): Room
    local Back: Frame = Kit.Make(Instance.new("Frame"), nil, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = Hidden,
        Size = UDim2.fromOffset(Kit.Width, Kit.Height),
        BackgroundTransparency = 1,
        ZIndex = 1
    })
    local Room: Room = {
        Back = Back,
        Zoom = Kit.Make(Instance.new("UIScale"), Back, {Scale = 1}),
        Animate = Sets[Name].Paint(Back),
        Model = nil
    }

    Back.Parent = Self.Stage.Frame
    Self.Rooms[Name] = Room

    return Room
end

local function AddFurniture(Self: Show, Name: string, Room: Room): Model
    local Model: Model = Instance.new("Model")
    Sets[Name].Furnish(Model, Self.Store)
    Model.WorldPivot = CFrame.identity
    Rig.Add(Model)
    Model:PivotTo(Self.Name == Name and CFrame.identity or Rig.Away)
    Model.Parent = Self.World
    Room.Model = Model

    return Model
end

local function AddPuppet(Self: Show, Name: string): Puppet.Puppet
    local New: Puppet.Puppet = Puppet.New(Name, Self.Store, Self.World)
    Puppet.Hide(New)
    Self.Puppets[Name] = New

    return New
end

function Show.Prepare(Self: Show, Name: string, Host: string, Guest: string?): Model?
    local Room: Room? = Self.Rooms[Name]
    if not Room then
        AddRoom(Self, Name)
        return nil
    end

    if not Room.Model then
        return AddFurniture(Self, Name, Room)
    end

    for _, v: string in {Host, Guest or Host} do
        if not Self.Puppets[v] then
            return AddPuppet(Self, v).Model
        end
    end

    return nil
end

local function Enter(Self: Show, State: State): ()
    local Old: Room? = Self.Rooms[Self.Name]
    if Self.Name ~= State.Name then
        local Room: Room = Self.Rooms[State.Name] or AddRoom(Self, State.Name)
        if Old then
            Old.Back.Position = Hidden
        end

        if Old and Old.Model then
            Old.Model:PivotTo(Rig.Away)
        end

        Self.Name = State.Name
        Room.Back.Position = Middle
        local Model: Model = Room.Model or AddFurniture(Self, State.Name, Room)
        Model:PivotTo(CFrame.identity)
    end

    for _, v: string in {Self.Host, Self.Guest or ""} do
        if v ~= State.Host and v ~= State.Guest and Self.Puppets[v] then
            Puppet.Hide(Self.Puppets[v])
        end
    end

    Self.Host, Self.Guest = State.Host, State.Guest
end

local function Listen(Speech: Kit.Speech?, Name: string): Kit.Speech?
    return Speech and Speech.Speaker == Name and Speech or nil
end

function Show.Draw(Self: Show, State: State?, Time: number, DeltaTime: number, Speech: Kit.Speech?): ()
    if not Stage.Show(Self.Stage, State and Stage.Whole or nil) or not State then
        return
    end

    if Self.Name ~= State.Name or Self.Host ~= State.Host or Self.Guest ~= State.Guest then
        Enter(Self, State)
    end

    local Look: Sets.Look, View: Shot, Room: Room = Sets[State.Name], Views[State.View], Self.Rooms[State.Name]
    local Guest: string? = State.Guest
    if Room.Zoom.Scale ~= View.Zoom then
        Room.Zoom.Scale = View.Zoom
    end

    if Room.Animate then
        Room.Animate(Time)
    end

    Scenery.Aim(
        Self.Camera,
        Vector3.new(View.Shift, Look.Eye + Look.Lift, 0),
        View.Height * Look.Zoom * (1 - State.Push * 0.06),
        View.Side,
        0.5,
        1
    )

    local Host: Puppet.Puppet = Self.Puppets[State.Host] or AddPuppet(Self, State.Host)
    local Place: CFrame = Guest and HostPlace or CFrame.new(0, Look.Lift, 0)
    Puppet.Pose(Host, Place, Time, DeltaTime, Listen(Speech, State.Host), Guest and 0.2 or View.Look, 0)
    if Guest then
        local Other: Puppet.Puppet = Self.Puppets[Guest] or AddPuppet(Self, Guest)
        Puppet.Pose(
            Other,
            GuestPlace,
            Time,
            DeltaTime,
            Listen(Speech, Guest),
            State.View == "Pair" and -GuestLook or 0,
            0
        )
    end
end

return Show