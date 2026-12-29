--!strict
local Kit = require(script.Parent.Kit)
local Types = require(script.Parent.Types)

local Height: number = 42
local BulbCount: number = 14
local BurnGap: number = 7.5
local BurnTime: number = 2.6
local Route: {Vector3} = {
    Vector3.new(-175, 26, -190),
    Vector3.new(-120, 34, -172),
    Vector3.new(-62, 43, -156),
    Vector3.new(-8, 44, -146),
    Vector3.new(44, 50, -150),
    Vector3.new(104, 64, -166),
    Vector3.new(170, 92, -196)
}
local Bright: Color3, Soft: Color3 = Color3.fromRGB(150, 74, 26), Color3.fromRGB(88, 38, 16)
local Bulb: Color3, Lamp: Color3 = Color3.fromRGB(255, 126, 44), Color3.fromRGB(255, 190, 120)
local BurnerId: number = 9114057128

local Balloon = {}

local function AddPilot(Folder: Instance): MeshPart
    local Pilot: MeshPart = Kit.Mesh(Folder, "Penguin", 6.4)
    Pilot.Name = "Pilot"

    return Pilot
end

local function AddFlame(Parent: Instance): ParticleEmitter
    return Kit.Emitter(Parent, {
        Color = ColorSequence.new(Color3.fromRGB(255, 226, 150), Color3.fromRGB(255, 110, 40)),
        Size = NumberSequence.new(2.2, 0.4),
        Transparency = NumberSequence.new(0.2, 1),
        Lifetime = NumberRange.new(0.35, 0.6),
        Speed = NumberRange.new(9, 13),
        SpreadAngle = Vector2.new(6, 6),
        EmissionDirection = Enum.NormalId.Top,
        Rate = 34,
        Brightness = 4
    })
end

local function AddGlow(Folder: Instance): MeshPart
    local Glow: MeshPart = Kit.Mesh(Folder, "Balloon", Height * 1.012)
    Glow.TextureID = ""
    Glow.Material = Enum.Material.Neon
    Glow.Color = Soft
    Glow.Transparency = 0.7

    return Glow
end

local function NewParts(Folder: Instance): ({BasePart}, {CFrame})
    local Parts: {BasePart} =
        {Kit.Mesh(Folder, "Balloon", Height), AddGlow(Folder), AddPilot(Folder), Kit.Dot(Folder)}
    local Offsets: {CFrame} = {
        CFrame.identity,
        CFrame.identity,
        CFrame.new(0, Height * -0.335, 0) * CFrame.Angles(0, math.pi, 0),
        CFrame.new(0, Height * -0.24, 0)
    }
    for Index = 1, BulbCount do
        local Turn: CFrame = CFrame.Angles(0, Index / BulbCount * math.pi * 2, 0)
        table.insert(Parts, Kit.Block(Folder, Vector3.one * 0.8, Bulb, Enum.Material.Neon, Enum.PartType.Ball))
        table.insert(Offsets, Turn * CFrame.new(0, Height * (0.12 + Index % 2 * 0.03), Height * 0.362))
    end

    return Parts, Offsets
end

local function GetPlace(Elapsed: number, Share: number): CFrame
    local Point: Vector3 = Kit.Curve(Route, Share) + Vector3.new(0, math.sin(Elapsed * 0.6) * 1.4, 0)
    local TurnX: number, TurnZ: number = math.sin(Elapsed * 0.5) * 0.03, math.sin(Elapsed * 0.7) * 0.045

    return CFrame.new(Point) * CFrame.Angles(TurnX, Elapsed * 0.05 + 0.4, TurnZ)
end

function Balloon.New(Stage: Types.Stage): Types.Act
    local Parts: {BasePart}, Offsets: {CFrame} = NewParts(Stage.Folder)
    local Places: {CFrame}, Shade: number, Glow: BasePart = {}, -1, Parts[2]
    local Flame: ParticleEmitter = AddFlame(Parts[4])
    local Hiss: Kit.Speaker = Kit.Speaker(Parts[4], BurnerId, 0.5, 200, true)
    local Light: PointLight =
        Kit.Make(Instance.new("PointLight"), Parts[4], {Color = Lamp, Range = 60, Brightness = 2, Shadows = false})

    return {
        Draw = function(Elapsed: number)
            local Place: CFrame = GetPlace(Elapsed, Elapsed / Stage.Length)
            for Index: number, v: CFrame in Offsets do
                Places[Index] = Place * v
            end

            Places[3] *= CFrame.Angles(0, math.sin(Elapsed * 0.8) * 0.5, math.sin(Elapsed * 5) * 0.1)
            workspace:BulkMoveTo(Parts, Places, Enum.BulkMoveMode.FireCFrameChanged)

            local Burn: number = Kit.Swell(Elapsed % BurnGap, 0.2, BurnTime, 0.7)
            Flame.Enabled = Burn > 0.3
            Kit.Fade(Hiss, Burn)
            local Step: number = math.round(Burn * 24)
            if Shade ~= Step then
                Shade = Step
                Glow.Transparency = 0.7 - Burn * 0.16
                Glow.Color = Soft:Lerp(Bright, Burn)
                Light.Brightness = 2 + Burn * 6
            end
        end
    }
end

return Balloon