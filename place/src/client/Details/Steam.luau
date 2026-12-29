--!strict
local Types = require(script.Parent.Parent.Core.Types)
local View = require(script.Parent.Parent.Core.View)

type Cup = {
    Position: Vector3,
    Steam: ParticleEmitter
}

local Rate: number = 2
local Reach: number = 38
local FullRate: number = 3.5

local Steam = {}

local function AddSteam(Cup: BasePart): ParticleEmitter
    local Rim: Attachment = Instance.new("Attachment")
    Rim.Name = "Rim"
    Rim.Parent = Cup
    Rim.WorldPosition = Cup.Position + Vector3.new(0, Cup.ExtentsSize.Y / 2, 0)

    local Puff: ParticleEmitter = Instance.new("ParticleEmitter")
    Puff.Name = "Steam"
    Puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
    Puff.Color = ColorSequence.new(Color3.fromRGB(255, 240, 224))
    Puff.Size = NumberSequence.new(0.3, 1.2)
    Puff.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.2, 0.55),
        NumberSequenceKeypoint.new(0.6, 0.8),
        NumberSequenceKeypoint.new(1, 1)
    })
    Puff.Lifetime = NumberRange.new(1.4, 2.4)
    Puff.Speed = NumberRange.new(0.5, 0.9)
    Puff.SpreadAngle = Vector2.new(9, 9)
    Puff.Rotation = NumberRange.new(0, 360)
    Puff.RotSpeed = NumberRange.new(-40, 40)
    Puff.LightInfluence = 0.7
    Puff.LightEmission = 0.05
    Puff.Rate = FullRate
    Puff.Parent = Rim

    return Puff
end

function Steam.Start(Context: Types.Context, Objects: {Instance}): ()
    local Cups: {Cup} = {}
    for _, v: Instance in Objects do
        if v:IsA("MeshPart") and (v.Name ~= "Kettle" or v:FindFirstAncestor("Bar")) then
            table.insert(Cups, {Position = v.Position, Steam = AddSteam(v)})
        end
    end

    Context.OnQuality(function(Settings: Types.Settings)
        for _, v: Cup in Cups do
            v.Steam.Rate = FullRate * Settings.Particles
        end
    end)
    Context.Every("Steam", Rate, function()
        for _, v: Cup in Cups do
            local Near: boolean = View.Distance(v.Position) < Reach
            if v.Steam.Enabled ~= Near then
                v.Steam.Enabled = Near
            end
        end
    end)
end

return Steam