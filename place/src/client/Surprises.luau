local Players: Players = game:GetService("Players")

type Context = {
    OnUpdate: (Function: (DeltaTime: number, Time: number) -> ()) -> (),
    Folder: (Name: string) -> Instance
}

local CheckStep: number = 0.25
local ShyDistance: number = 9
local PeekDelay: number = 1.5
local DarkWindow: Color3 = Color3.fromRGB(34, 20, 12)
local StarGap: number = 40
local StarTime: number = 1.3
local StarReach: number = 860
local StarTail: number = 0.45

local function AddEyes(Window: BasePart): {BasePart}
    local Eyes: {BasePart} = {}
    for _, Side: number in {-0.11, 0.11} do
        local Eye: Part = Instance.new("Part")
        Eye.Name = "Eye"
        Eye.Shape = Enum.PartType.Ball
        Eye.Anchored = true
        Eye.CanCollide = false
        Eye.CanTouch = false
        Eye.CanQuery = false
        Eye.CastShadow = false
        Eye.Material = Enum.Material.Neon
        Eye.Color = Color3.fromRGB(230, 220, 190)
        Eye.Size = Vector3.one * 0.09
        Eye.Position = Window.Position + Vector3.new(-0.09, -0.12, Side)
        Eye.Transparency = 1
        Eye.Parent = Window
        table.insert(Eyes, Eye)
    end

    return Eyes
end

local function AddStar(): (Beam, Attachment, Attachment)
    local Home: Part = Instance.new("Part")
    Home.Name = "ShootingStar"
    Home.Anchored = true
    Home.CanCollide = false
    Home.CanTouch = false
    Home.CanQuery = false
    Home.Transparency = 1
    Home.Position = Vector3.zero

    local Head: Attachment = Instance.new("Attachment")
    Head.Parent = Home
    local Tail: Attachment = Instance.new("Attachment")
    Tail.Parent = Home

    local Star: Beam = Instance.new("Beam")
    Star.Attachment0 = Head
    Star.Attachment1 = Tail
    Star.Color = ColorSequence.new(Color3.fromRGB(255, 252, 240), Color3.fromRGB(150, 190, 255))
    Star.Transparency = NumberSequence.new(0, 1)
    Star.Width0 = 6
    Star.Width1 = 1
    Star.FaceCamera = true
    Star.LightEmission = 1
    Star.LightInfluence = 0
    Star.Brightness = 4
    Star.Enabled = false
    Star.Parent = Home
    Home.Parent = workspace.Effects

    return Star, Head, Tail
end

local function GetSky(Angle: number, Height: number): Vector3
    return Vector3.new(math.sin(Angle) * math.cos(Height), math.sin(Height), -math.cos(Angle) * math.cos(Height))
        * StarReach
end

local function Start(Context: Context): ()
    local Window: BasePart = Context.Folder("Cabin"):WaitForChild("Stairs"):WaitForChild("Glow")
    local Bright: Color3 = Window.Color
    local Eyes: {BasePart} = AddEyes(Window)
    local Star: Beam, Head: Attachment, Tail: Attachment = AddStar()

    local Snowmen: {BasePart} = {}
    for _, v: Instance in Context.Folder("Outside"):WaitForChild("Details"):WaitForChild("Yard"):GetChildren() do
        if v.Name == "Snowman" then
            table.insert(Snowmen, v)
        end
    end

    local Wait: number, Near: number = 0, 0
    Context.OnUpdate(function(DeltaTime: number, Time: number)
        local Age: number = Time % StarGap / StarTime
        Star.Enabled = Age < 1
        if Age < 1 then
            local Shuffle: Random = Random.new(Time // StarGap)
            local Angle: number, Height: number = Shuffle:NextNumber(-0.8, 0.05), Shuffle:NextNumber(0.5, 0.62)
            local From: Vector3 = GetSky(Angle, Height)
            local To: Vector3 = GetSky(Angle + (Shuffle:NextNumber() < 0.5 and 0.45 or -0.45), Height - 0.16)
            Head.Position = From:Lerp(To, Age)
            Tail.Position = From:Lerp(To, math.max(Age - StarTail, 0))
        end

        Wait -= DeltaTime
        if Wait > 0 then
            return
        end

        Wait = CheckStep
        local View: CFrame = workspace.CurrentCamera.CFrame
        for _, v: BasePart in Snowmen do
            local Way: Vector3 = View.Position - v.Position
            if View.LookVector:Dot(-Way.Unit) < 0.2 then
                v.CFrame = CFrame.lookAlong(v.Position, Way * Vector3.new(1, 0, 1))
            end
        end

        local Character: Model? = Players.LocalPlayer.Character
        local Shy: boolean = Character ~= nil
            and (Character:GetPivot().Position - Window.Position).Magnitude < ShyDistance
        Near = Shy and Near + CheckStep or 0
        Window.Color = Shy and DarkWindow or Bright
        for _, v: BasePart in Eyes do
            v.Transparency = Near > PeekDelay and Near % 3 > CheckStep and 0 or 1
        end
    end)
end

return {Start = Start}