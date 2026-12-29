type Context = {
    Quality: number,
    OnUpdate: (Function: (DeltaTime: number, Time: number) -> ()) -> (),
    Folder: (Name: string) -> Instance
}

local CoalStep: number = 0.1
local CoalLow: Color3 = Color3.fromRGB(120, 22, 6)
local CoalHigh: Color3 = Color3.fromRGB(255, 132, 40)

local function Start(Context: Context): ()
    local Fire: Instance = Context.Folder("Effects"):WaitForChild("Fire")
    local Sparks: ParticleEmitter = Fire:FindFirstChild("Sparks", true)
    local Lamp: BasePart = Fire:FindFirstChild("Lamp")
    local LampHome: Vector3 = Lamp.Position
    local Lights: {[Light]: number} = {}
    local Coals: {BasePart} = {}

    for _, v: Instance in Fire:GetDescendants() do
        if v:IsA("Light") then
            Lights[v] = v.Brightness
        elseif v.Name == "Coal" then
            table.insert(Coals, v)
        end
    end

    local NextPop: number, Pop: number, CoalWait: number = 4, 0, 0
    Context.OnUpdate(function(DeltaTime: number, Time: number)
        NextPop -= DeltaTime
        Pop = math.max(Pop - DeltaTime * 2.5, 0)
        if NextPop <= 0 then
            NextPop = 3 + math.random() * 9
            Pop = 0.35
            Sparks:Emit(4 * Context.Quality)
        end

        local Slow: number = math.noise(Time * 1.1, 1) * 0.22
        local Quick: number = math.noise(Time * 5.3, 2) * 0.16 + math.noise(Time * 13, 3) * 0.07
        for Light: Light, Brightness: number in Lights do
            Light.Brightness = Brightness * (1 + Slow + Quick + Pop)
        end

        if Context.Quality == 3 then
            Lamp.Position = LampHome + Vector3.new(0, math.noise(Time * 2.3, 4) * 0.35, math.noise(Time * 1.7, 5) * 0.5)
        end

        CoalWait -= DeltaTime
        if CoalWait > 0 then
            return
        end

        CoalWait = CoalStep
        for Index: number, v: BasePart in Coals do
            local Heat: number = math.clamp(0.5 + math.noise(Time * 0.45, Index * 3.7) * 1.1 + Pop, 0, 1)
            v.Color = CoalLow:Lerp(CoalHigh, Heat)
        end
    end)
end

return {Start = Start}