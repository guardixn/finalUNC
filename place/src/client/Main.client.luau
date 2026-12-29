local Lighting: Lighting = game:GetService("Lighting")
local RunService: RunService = game:GetService("RunService")
local UserInputService: UserInputService = game:GetService("UserInputService")

type Update = (DeltaTime: number, Time: number) -> ()
type Context = {
    Quality: number,
    OnUpdate: (Function: Update) -> (),
    OnQuality: (Function: (Quality: number) -> ()) -> (),
    Folder: (Name: string) -> Instance
}

local MinRate: {number} = {0, 27, 45}
local ParticleShare: {number} = {0.35, 0.7, 1}
local LowExposure: number = -0.25
local RateWindow: number = 5
local WarmUp: number = 12
local TimeWrap: number = 7200

local Updates: {Update} = {}
local QualityChanged: BindableEvent = Instance.new("BindableEvent")
local Context: Context

local function GetStartQuality(): number
    local Level: number = UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
    if Level == 0 then
        return UserInputService.PreferredInput == Enum.PreferredInput.Touch and 2 or 3
    end

    return Level <= 3 and 1 or Level <= 6 and 2 or 3
end

local function SetQuality(Quality: number): ()
    if Context.Quality == Quality then
        return
    end

    Context.Quality = Quality
    script:SetAttribute("Quality", Quality)
    QualityChanged:Fire(Quality)
end

Context = {
    Quality = GetStartQuality(),
    OnUpdate = function(Function: Update)
        table.insert(Updates, Function)
    end,
    OnQuality = function(Function: (Quality: number) -> ())
        QualityChanged.Event:Connect(Function)
        Function(Context.Quality)
    end,
    Folder = function(Name: string)
        return workspace:WaitForChild(Name)
    end
}

script:SetAttribute("Quality", Context.Quality)
script:GetAttributeChangedSignal("Quality"):Connect(function()
    SetQuality(math.clamp(script:GetAttribute("Quality") or 3, 1, 3))
end)

if not game:IsLoaded() then
    game.Loaded:Wait()
end

for _, v: Instance in script.Parent:GetChildren() do
    if not v:IsA("ModuleScript") then
        continue
    end

    task.spawn(function()
        local Success: boolean, Result: string? = pcall(function()
            require(v).Start(Context)
        end)

        if not Success then
            warn(`{v.Name} did not start: {Result}`)
        end
    end)
end

local FullExposure: number = Lighting.ExposureCompensation
local function ScaleScene(Quality: number): ()
    Lighting.ExposureCompensation = FullExposure + (Quality < 3 and LowExposure or 0)

    for _, v: Instance in workspace:GetDescendants() do
        if v:IsA("ParticleEmitter") and not v:FindFirstAncestor("Fire") then
            v:SetAttribute("FullRate", v:GetAttribute("FullRate") or v.Rate)
            v.Rate = v:GetAttribute("FullRate") * ParticleShare[Quality]
        elseif v:IsA("Light") and (v.Shadows or v:GetAttribute("FullShadows")) then
            v:SetAttribute("FullShadows", true)
            v.Shadows = Quality > 1
        end
    end

    for _, v: Instance in Lighting:GetChildren() do
        if v:IsA("PostEffect") then
            v.Enabled = Quality > 1 or v:IsA("ColorCorrectionEffect")
        end
    end
end
Context.OnQuality(ScaleScene)

local Focused: boolean = true
UserInputService.WindowFocusReleased:Connect(function()
    Focused = false
end)
UserInputService.WindowFocused:Connect(function()
    Focused = true
end)

local Frames: number, Elapsed: number, Slow: number = 0, -WarmUp, 0
local function WatchRate(DeltaTime: number): ()
    if not Focused then
        Frames, Elapsed = 0, 0
        return
    end

    Frames += Elapsed >= 0 and 1 or 0
    Elapsed += DeltaTime
    if Elapsed < RateWindow then
        return
    end

    Slow = Frames / Elapsed < MinRate[Context.Quality] and Slow + 1 or 0
    if Slow == 2 then
        Slow = 0
        SetQuality(Context.Quality - 1)
    end

    Frames, Elapsed = 0, 0
end

RunService.PreRender:Connect(function(DeltaTime: number)
    local Time: number = workspace:GetServerTimeNow() % TimeWrap

    for Index = #Updates, 1, -1 do
        local Success: boolean, Result: string? = pcall(Updates[Index], DeltaTime, Time)
        if not Success then
            table.remove(Updates, Index)
            warn(`An update stopped: {Result}`)
        end
    end

    WatchRate(DeltaTime)
end)