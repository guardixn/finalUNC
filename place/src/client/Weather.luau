local Lighting: Lighting = game:GetService("Lighting")

type Context = {
    Quality: number,
    OnUpdate: (Function: (DeltaTime: number, Time: number) -> ()) -> (),
    Folder: (Name: string) -> Instance
}
type Layer = {
    Volume: BasePart,
    Flakes: ParticleEmitter,
    Home: Vector3,
    Rate: number
}
type Ray = {
    Beam: Beam,
    Foot: Attachment,
    Head: Attachment,
    FootHome: Vector3,
    HeadHome: Vector3,
    Brightness: number
}

local WindStep: number = 0.15
local AuroraSlices: number = 5
local SnowShare: {number} = {0.5, 0.75, 1}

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
        local Flakes: ParticleEmitter = v:FindFirstChild("Flakes")
        table.insert(Layers, {
            Volume = v,
            Flakes = Flakes,
            Home = v.Position,
            Rate = Flakes:GetAttribute("FullRate") or Flakes.Rate
        })
    end

    return Layers
end

local function GetRays(Aurora: Instance): {Ray}
    local Rays: {Ray} = {}
    for _, v: Instance in Aurora:GetChildren() do
        if v:IsA("Beam") then
            table.insert(Rays, {
                Beam = v,
                Foot = v.Attachment0,
                Head = v.Attachment1,
                FootHome = v.Attachment0.Position,
                HeadHome = v.Attachment1.Position,
                Brightness = v.Brightness
            })
        end
    end

    return Rays
end

local function MoveRay(Ray: Ray, Time: number): ()
    local Along: Vector3 = Vector3.yAxis:Cross(Ray.FootHome).Unit
    local Place: number = Ray.FootHome:Dot(Vector3.new(0.004, 0, 0.004))
    local Drift: number = math.sin(Time * 0.05 + Place * 1.7) * 42 + math.sin(Time * 0.021 + Place) * 60
    local Lift: number = math.sin(Time * 0.04 + Place * 2.3) * 22
    local Lean: number = math.sin(Time * 0.09 + Place * 3.1) * 26

    Ray.Foot.Position = Ray.FootHome + Along * Drift + Vector3.new(0, Lift, 0)
    Ray.Head.Position = Ray.HeadHome + Along * (Drift + Lean) + Vector3.new(0, Lift * 1.6, 0)
    Ray.Beam.Brightness = Ray.Brightness * (0.75 + math.noise(Time * 0.16, Place * 2.4) * 0.9)
end

local function Start(Context: Context): ()
    local Effects: Instance = Context.Folder("Effects")
    local Layers: {Layer} = GetLayers(Effects:WaitForChild("Snow"))
    local Rays: {Ray} = GetRays(Effects:WaitForChild("Aurora"))
    local Atmosphere: Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
    local Density: number, Haze: number = Atmosphere.Density, Atmosphere.Haze

    local Wait: number, Slice: number = 0, 0
    Context.OnUpdate(function(DeltaTime: number, Time: number)
        if Context.Quality > 1 then
            Slice = Slice % AuroraSlices + 1
            for Index = Slice, #Rays, AuroraSlices do
                MoveRay(Rays[Index], Time)
            end
        end

        Wait -= DeltaTime
        if Wait > 0 then
            return
        end

        Wait = WindStep
        local Wind: Vector3, Flurry: number = GetWeather(Time)
        workspace.GlobalWind = Wind
        Atmosphere.Density = Density + Flurry * 0.05
        Atmosphere.Haze = Haze + Flurry * 0.8

        for _, v: Layer in Layers do
            v.Volume.Position = v.Home - Wind * v.Flakes.Lifetime.Max * 0.5
            v.Flakes.Rate = v.Rate * SnowShare[Context.Quality] * (0.65 + Flurry * 0.35)
        end
    end)
end

return {Start = Start}