--!strict
local Kit = require(script.Parent.Kit)
local Rig = require(script.Parent.Rig)
local Scenery = require(script.Parent.Scenery)

type Cloud = {
    Puffs: {Part},
    Offsets: {Vector3},
    Flakes: {Part},
    Phase: number,
    Depth: number,
    Height: number
}

local Count: number = 4
local PuffCount: number = 5
local FlakeCount: number = 6
local Edge: number = 7.5
local White: Color3 = Color3.fromRGB(244, 247, 255)

local Clouds = {}

local function AddPuff(World: Instance, Dice: Random, Index: number): (Part, Vector3)
    local Size: number = Dice:NextNumber(0.8, 1.3) - math.abs(Index - 3) * 0.16
    local Puff: Part = Scenery.Block(World, Vector3.new(Size * 1.3, Size * 0.85, Size), CFrame.identity, White)
    local Shape: SpecialMesh = Instance.new("SpecialMesh")
    Shape.MeshType = Enum.MeshType.Sphere
    Shape.Parent = Puff

    return Puff, Vector3.new((Index - 3) * 0.55, Dice:NextNumber(-0.1, 0.22), Dice:NextNumber(-0.25, 0.25))
end

local function AddCloud(World: Instance, Dice: Random, Index: number): Cloud
    local Cloud: Cloud = {
        Puffs = {},
        Offsets = {},
        Flakes = {},
        Phase = Index / Count + 0.09,
        Depth = Index % 2 * 3.4 - 1.4,
        Height = 4.6 + Index % 3 * 0.5
    }

    for Puff = 1, PuffCount do
        Cloud.Puffs[Puff], Cloud.Offsets[Puff] = AddPuff(World, Dice, Puff)
    end

    for Flake = 1, FlakeCount do
        Cloud.Flakes[Flake] =
            Scenery.Block(World, Vector3.one * 0.09, CFrame.identity, Kit.Colors.White, Enum.Material.Neon)
    end

    return Cloud
end

local function Draw(Cloud: Cloud, Time: number): ()
    local X: number = Edge - (Cloud.Phase + Time * 0.012) % 1 * Edge * 2
    local Center: Vector3 = Vector3.new(X, Cloud.Height, Cloud.Depth)
    local Size: number = math.clamp((Edge - math.abs(X)) / 1.2, 0.02, 1)
    local Shown: boolean = Size > 0.3

    for Index: number, v: Part in Cloud.Puffs do
        v.CFrame = Shown and CFrame.new(Center + Cloud.Offsets[Index] * Size) or Rig.Away
    end

    for Index: number, v: Part in Cloud.Flakes do
        local Fall: number = (Time * 0.4 + Index / FlakeCount) % 1
        local Place: Vector3 = Vector3.new(
            (Index - 3.5) * 0.36 + math.sin(Time + Index) * 0.1,
            -0.4 - Fall * 2,
            math.sin(Index * 2.1) * 0.3
        )
        v.CFrame = Shown and CFrame.new(Center + Place) or Rig.Away
    end
end

function Clouds.New(World: Instance): (Time: number) -> ()
    local Dice: Random = Random.new(11)
    local List: {Cloud} = {}
    local Sky: Model = Instance.new("Model")
    for Index = 1, Count do
        List[Index] = AddCloud(Sky, Dice, Index)
    end

    Rig.Add(Sky)
    Sky.Parent = World

    return function(Time: number)
        for _, v: Cloud in List do
            Draw(v, Time)
        end
    end
end

return Clouds