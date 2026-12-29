--!strict
local Types = require(script.Parent.Core.Types)
local View = require(script.Parent.Core.View)

type Flicker = {
    Light: Light,
    Brightness: number
}

local LightRate: number = 30
local LampRate: number = 20
local CoalRate: number = 8
local LampReach: number = 34
local CoalReach: number = 45
local Shades: number = 24
local CoalLow: Color3 = Color3.fromRGB(120, 22, 6)
local CoalHigh: Color3 = Color3.fromRGB(255, 132, 40)

local Pop: number = 0

local function StartLights(Context: Types.Context, Fire: Instance): ()
    local Sparks: ParticleEmitter = Fire:FindFirstChild("Sparks", true) :: ParticleEmitter
    local Lights: {Flicker} = {}
    for _, v: Instance in Fire:GetDescendants() do
        if v:IsA("Light") then
            table.insert(Lights, {Light = v, Brightness = v.Brightness})
        end
    end

    local NextPop: number, Share: number = 4, 1
    Context.OnQuality(function(Settings: Types.Settings)
        Share = Settings.Particles
    end)
    Context.Every("Fire lights", LightRate, function(DeltaTime: number, Time: number)
        NextPop -= DeltaTime
        Pop = math.max(Pop - DeltaTime * 2.5, 0)
        if NextPop <= 0 then
            NextPop = 3 + math.random() * 9
            Pop = 0.35
            Sparks:Emit(math.ceil(12 * Share))
        end

        local Slow: number = math.noise(Time * 1.1, 1) * 0.22
        local Quick: number = math.noise(Time * 5.3, 2) * 0.16 + math.noise(Time * 13, 3) * 0.07
        for _, v: Flicker in Lights do
            v.Light.Brightness = v.Brightness * (1 + Slow + Quick + Pop)
        end
    end)
end

local function StartLamp(Context: Types.Context, Lamp: BasePart): ()
    local Home: Vector3 = Lamp.Position
    local Moves: boolean = true

    Context.OnQuality(function(Settings: Types.Settings)
        Moves = Settings.FireMoves
        Lamp.Position = Home
    end)
    Context.Every("Fire lamp", LampRate, function(_: number, Time: number)
        Lamp.Position = Home + Vector3.new(0, math.noise(Time * 2.3, 4) * 0.35, math.noise(Time * 1.7, 5) * 0.5)
    end, function()
        return Moves and View.Near(Home, 8, LampReach)
    end)
end

local function StartCoals(Context: Types.Context, Fire: Instance, Home: Vector3): ()
    local Coals: {BasePart}, Shown: {number}, Colors: {Color3} = {}, {}, {}
    for _, v: Instance in Fire:GetDescendants() do
        if v.Name == "Coal" and v:IsA("BasePart") then
            table.insert(Coals, v)
            table.insert(Shown, 0)
        end
    end

    for Index = 0, Shades do
        Colors[Index] = CoalLow:Lerp(CoalHigh, Index / Shades)
    end

    Context.Every("Coals", CoalRate, function(_: number, Time: number)
        for Index: number, v: BasePart in Coals do
            local Heat: number = math.clamp(0.5 + math.noise(Time * 0.45, Index * 3.7) * 1.1 + Pop, 0, 1)
            local Shade: number = math.round(Heat * Shades)
            if Shown[Index] ~= Shade then
                Shown[Index] = Shade
                v.Color = Colors[Shade]
            end
        end
    end, function()
        return View.Near(Home, 3, CoalReach)
    end)
end

local function Start(Context: Types.Context): ()
    local Fire: Instance = Context.Folder("Effects"):WaitForChild("Fire")
    local Lamp: BasePart = Fire:WaitForChild("Lamp") :: BasePart

    StartLights(Context, Fire)
    StartLamp(Context, Lamp)
    StartCoals(Context, Fire, Lamp.Position)
end

return {Start = Start}