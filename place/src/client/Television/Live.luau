--!strict
local Actors = require(script:WaitForChild("Actors"))
local Aurora = require(script:WaitForChild("Aurora"))
local Fireworks = require(script:WaitForChild("Fireworks"))
local Kit = require(script.Parent.Kit)
local Meteors = require(script:WaitForChild("Meteors"))
local Plays = require(script:WaitForChild("Plays"))
local Storm = require(script:WaitForChild("Storm"))
local Whale = require(script:WaitForChild("Whale"))

type Draw = (Elapsed: number) -> ()
export type Live = {
    Parent: Instance,
    Store: Instance,
    Name: string,
    Layer: Frame?,
    Draw: Draw?
}

local Hidden: UDim2 = UDim2.fromOffset(Kit.Width * 3, 0)
local Paintings: {[string]: (Layer: Frame) -> Draw} = {
    Aurora = Aurora,
    Fireworks = Fireworks,
    Meteors = Meteors,
    Storm = Storm,
    Whale = Whale
}

local Live = {}

function Live.New(Parent: Instance, Store: Instance): Live
    return {Parent = Parent, Store = Store, Name = "", Layer = nil, Draw = nil}
end

local function Clear(Self: Live): ()
    if Self.Layer then
        Self.Layer:Destroy()
    end

    Self.Name, Self.Layer, Self.Draw = "", nil, nil
end

function Live.Prepare(Self: Live, Name: string): ()
    if Self.Name == Name then
        return
    end

    Clear(Self)

    local Layer: Frame = Kit.Frame(Self.Parent, 0, 0, Kit.Width, Kit.Height, nil, 2)
    local Paint: ((Layer: Frame) -> Draw)? = Paintings[Name]
    Layer.Position = Hidden
    Self.Name, Self.Layer = Name, Layer
    Self.Draw = Paint and Paint(Layer) or Actors.New(Layer, Self.Store, Plays[Name])
end

function Live.Show(Self: Live, Name: string?, Elapsed: number, IsPlanned: boolean): ()
    if not Name then
        if Self.Layer and not IsPlanned then
            Clear(Self)
        end

        return
    end

    Live.Prepare(Self, Name)
    if Self.Layer and Self.Layer.Position ~= UDim2.new() then
        Self.Layer.Position = UDim2.new()
    end

    if Self.Draw then
        Self.Draw(Elapsed)
    end
end

return Live