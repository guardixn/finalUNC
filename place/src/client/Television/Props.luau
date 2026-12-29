--!strict
local Rig = require(script.Parent.Rig)

type Prop = {
    Model: Model,
    Tall: number
}
export type Props = {
    Store: Instance,
    World: Instance,
    Loaded: {[string]: Prop},
    Name: string,
    Current: Prop?
}

local Props = {}

function Props.New(Store: Instance, World: Instance): Props
    return {Store = Store, World = World, Loaded = {}, Name = "", Current = nil}
end

function Props.Load(Self: Props, Name: string): Prop
    local Known: Prop? = Self.Loaded[Name]
    if Known then
        return Known
    end

    local Model: Model = (Self.Store:FindFirstChild(Name) :: Model):Clone()
    local Prop: Prop = {Model = Model, Tall = Model:GetExtentsSize().Y}
    Rig.Add(Model)
    Model:PivotTo(Rig.Away)
    Model.Parent = Self.World
    Self.Loaded[Name] = Prop

    return Prop
end

function Props.Show(Self: Props, Name: string): boolean
    if Self.Name == Name then
        return false
    end

    if Self.Current then
        Self.Current.Model:PivotTo(Rig.Away)
    end

    Self.Name, Self.Current = Name, Props.Load(Self, Name)

    return true
end

return Props