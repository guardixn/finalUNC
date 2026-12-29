--!strict
local Lighting: Lighting = game:GetService("Lighting")
local TweenService: TweenService = game:GetService("TweenService")

local Types = require(script.Parent.Core.Types)

type Source = {
    Emitter: ParticleEmitter,
    Rate: number
}

local Fade: TweenInfo = TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local function Load(): ({Source}, {Light})
    local Sources: {Source}, Lamps: {Light} = {}, {}
    for _, v: Instance in workspace:GetDescendants() do
        if v:IsA("ParticleEmitter") and not v:FindFirstAncestor("Fire") and not v:FindFirstAncestor("Snow") then
            table.insert(Sources, {Emitter = v, Rate = v.Rate})
        elseif v:IsA("Light") and v.Shadows then
            table.insert(Lamps, v)
        end
    end

    return Sources, Lamps
end

local function FadeBloom(Bloom: BloomEffect, Intensity: number): ()
    local Shown: boolean = Intensity > 0
    if Bloom.Enabled == Shown then
        return
    end

    local Change: Tween = TweenService:Create(Bloom, Fade, {Intensity = Intensity})
    Bloom.Enabled = true
    Change:Play()
    Change.Completed:Once(function(State: Enum.PlaybackState)
        if State == Enum.PlaybackState.Completed then
            Bloom.Enabled = Shown
        end
    end)
end

local function Start(Context: Types.Context): ()
    local Sources: {Source}, Lamps: {Light} = Load()
    local Exposure: number = Lighting.ExposureCompensation
    local Bloom: BloomEffect = Lighting:FindFirstChildOfClass("BloomEffect") :: BloomEffect
    local Glow: number = Bloom.Intensity

    Context.OnQuality(function(Settings: Types.Settings)
        for _, v: Source in Sources do
            v.Emitter.Rate = v.Rate * Settings.Particles
        end

        for _, v: Light in Lamps do
            v.Shadows = Settings.LampShadows
        end

        TweenService:Create(Lighting, Fade, {ExposureCompensation = Exposure + Settings.Exposure}):Play()
        FadeBloom(Bloom, Settings.Bloom and Glow or 0)
    end)
end

return {Start = Start}