--!strict
local Lighting: Lighting = game:GetService("Lighting")

local Types = require(script.Parent.Parent.Core.Types)

type Layer = {
    Volume: BasePart,
    Flakes: ParticleEmitter,
    Home: Vector3,
    Lead: number,
    Rate: number
}

local Rate: number = 6
local StormSpeed: number = 17

local Storm: number = 0

local Wind = {}

function Wind.SetStorm(Value: number): ()
    Storm = Value
end

local function GetWeather(Time: number): (Vector3, number)
    local Flurry: number = math.clamp((math.noise(Time * 0.012, 9.5) - 0.12) * 3.2, 0, 1)
    local Swell: number = math.clamp(0.5 + math.noise(Time * 0.09, 5.5) * 0.9, 0, 1)
    local Side: number = math.clamp(math.noise(Time * 0.016, 2.5) * 3.2, -1, 1)
    local Speed: number = 1.2 + Swell * Swell * 3.6 + Flurry * 4.5
    local Away: number = -0.16 + math.noise(Time * 0.05, 7.5) * 0.16

    return Vector3.new(Side * Speed, 0, Away * Speed), Flurry
end

local function GetLayers(Snow: Instance): {Layer}
    local Layers: {Layer} = {}
    for _, v: Instance in Snow:GetChildren() do
        local Flakes: ParticleEmitter? = v:FindFirstChildOfClass("ParticleEmitter")
        if Flakes and v:IsA("BasePart") then
            table.insert(Layers, {
                Volume = v,
                Flakes = Flakes,
                Home = v.Position,
                Lead = Flakes.Lifetime.Max * 0.5,
                Rate = Flakes.Rate
            })
        end
    end

    return Layers
end

function Wind.Start(Context: Types.Context, Snow: Instance): ()
    local Layers: {Layer} = GetLayers(Snow)
    local Air: Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") :: Atmosphere
    local Density: number, Haze: number, Share: number = Air.Density, Air.Haze, 1

    Context.OnQuality(function(Settings: Types.Settings)
        Share = Settings.Snow
    end)
    Context.Every("Wind", Rate, function(_: number, Time: number)
        local Blow: Vector3, Flurry: number = GetWeather(Time)
        Blow += Vector3.new(StormSpeed, 0, 3) * Storm
        Flurry = math.max(Flurry, Storm)

        workspace.GlobalWind = Blow
        Air.Density = Density + Flurry * 0.05 + Storm * 0.13
        Air.Haze = Haze + Flurry * 0.8 + Storm * 2.2
        for _, v: Layer in Layers do
            v.Volume.Position = v.Home - Blow * v.Lead
            v.Flakes.Rate = v.Rate * Share * (0.65 + Flurry * 0.35 + Storm * 0.7)
        end
    end)
end

return Wind