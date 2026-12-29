local CollectionService: CollectionService = game:GetService("CollectionService")

type Context = {
    Quality: number,
    OnUpdate: (Function: (DeltaTime: number, Time: number) -> ()) -> (),
    Folder: (Name: string) -> Instance
}
type Body = {
    Size: Vector3,
    Home: CFrame
}
type Lantern = {
    Hook: Vector3,
    Parts: {BasePart},
    Offsets: {CFrame},
    Places: {CFrame},
    Phase: number
}

local BreathTime: number = 3.4
local SwingTime: number = 2
local LanternReach: number = 130
local LanternFrame: {[string]: boolean} = {Post = true, Arm = true, Brace = true}

local function Find(Root: Instance, Names: {[string]: boolean}, Tag: string): {any}
    local Found: {any} = CollectionService:GetTagged(Tag)
    for _, v: Instance in Root:GetDescendants() do
        if Names[v.Name] and not v:HasTag(Tag) then
            table.insert(Found, v)
        end
    end

    return Found
end

local function AddSteam(Cup: BasePart): ()
    local Rim: Attachment = Instance.new("Attachment")
    Rim.Name = "Rim"
    Rim.Parent = Cup
    Rim.WorldPosition = Cup.Position + Vector3.new(0, Cup.ExtentsSize.Y / 2, 0)

    local Steam: ParticleEmitter = Instance.new("ParticleEmitter")
    Steam.Name = "Steam"
    Steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
    Steam.Color = ColorSequence.new(Color3.fromRGB(255, 240, 224))
    Steam.Size = NumberSequence.new(0.3, 1.2)
    Steam.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.2, 0.55),
        NumberSequenceKeypoint.new(0.6, 0.8),
        NumberSequenceKeypoint.new(1, 1)
    })
    Steam.Lifetime = NumberRange.new(1.4, 2.4)
    Steam.Speed = NumberRange.new(0.5, 0.9)
    Steam.SpreadAngle = Vector2.new(9, 9)
    Steam.Rotation = NumberRange.new(0, 360)
    Steam.RotSpeed = NumberRange.new(-40, 40)
    Steam.LightInfluence = 0.7
    Steam.LightEmission = 0.05
    Steam.Rate = 3.5
    Steam.Parent = Rim
end

local function GetLantern(Model: Instance): Lantern?
    local Hook: BasePart? = Model:FindFirstChild("Hook")
    if not Hook or Hook.Position.Magnitude > LanternReach then
        return
    end

    local Lantern: Lantern = {
        Hook = Hook.Position + Vector3.new(0, Hook.Size.Y / 2, 0),
        Parts = {},
        Offsets = {},
        Places = {},
        Phase = Hook.Position.X * 0.37 + Hook.Position.Z * 0.21
    }

    for _, v: Instance in Model:GetChildren() do
        if v:IsA("BasePart") and not LanternFrame[v.Name] and (v.Position - Hook.Position).Magnitude < 1.7 then
            table.insert(Lantern.Parts, v)
            table.insert(Lantern.Offsets, CFrame.new(-Lantern.Hook) * v.CFrame)
        end
    end

    return Lantern
end

local function SwingLantern(Lantern: Lantern, Time: number): ()
    local Wind: Vector3 = workspace.GlobalWind
    local Swing: number = 0.02 + Wind.Magnitude * 0.014
    local TurnX: number = math.sin(Time * 1.7 + Lantern.Phase) * Swing * 0.6 - Wind.Z * 0.012
    local TurnZ: number = math.sin(Time * 1.3 + Lantern.Phase * 2) * Swing + Wind.X * 0.012
    local Pivot: CFrame = CFrame.new(Lantern.Hook) * CFrame.Angles(TurnX, 0, TurnZ)

    for Index: number, v: CFrame in Lantern.Offsets do
        Lantern.Places[Index] = Pivot * v
    end
    workspace:BulkMoveTo(Lantern.Parts, Lantern.Places, Enum.BulkMoveMode.FireCFrameChanged)
end

local function Start(Context: Context): ()
    local Furniture: Instance = Context.Folder("Furniture")
    for _, v: BasePart in Find(Furniture, {Mug = true, CocoaMug = true, Kettle = true}, "Steam") do
        if v:IsA("MeshPart") and (v.Name ~= "Kettle" or v:FindFirstAncestor("Bar")) then
            AddSteam(v)
        end
    end

    local Bodies: {[BasePart]: Body} = {}
    for _, v: Instance in Find(Furniture, {Cat = true}, "Breathes") do
        local Part: BasePart? = v:IsA("BasePart") and v or v:FindFirstChildWhichIsA("BasePart", true)
        if Part then
            Bodies[Part] = {Size = Part.Size, Home = Part.CFrame}
        end
    end

    local Pendulums: {[PVInstance]: CFrame} = {}
    for _, v: PVInstance in Find(Furniture, {Pendulum = true}, "Pendulum") do
        Pendulums[v] = v:GetPivot()
    end

    local Lanterns: {Lantern} = {}
    for _, v: Instance in Find(Context.Folder("Outside"), {Lantern = true}, "Sways") do
        table.insert(Lanterns, GetLantern(v))
    end

    Context.OnUpdate(function(_: number, Time: number)
        local Breath: number = math.sin(Time * math.pi * 2 / BreathTime)
        for Part: BasePart, v: Body in Bodies do
            local Rise: number = v.Size.Y * 0.03 * Breath
            Part.Size = v.Size + Vector3.new(v.Size.X * 0.012 * Breath, Rise, 0)
            Part.CFrame = v.Home * CFrame.new(0, Rise / 2, 0)
        end

        for Object: PVInstance, Home: CFrame in Pendulums do
            Object:PivotTo(Home * CFrame.Angles(0, 0, math.sin(Time * math.pi * 2 / SwingTime) * 0.16))
        end

        if Context.Quality > 1 then
            for _, v: Lantern in Lanterns do
                SwingLantern(v, Time)
            end
        end
    end)
end

return {Start = Start}