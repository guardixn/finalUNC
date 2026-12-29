--!strict
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Make = require(script.Parent.Parent.Core.Make)

export type Speaker = {
    Player: AudioPlayer,
    Volume: number
}

local Ground: RaycastParams = RaycastParams.new()
Ground.FilterType = Enum.RaycastFilterType.Include
Ground.FilterDescendantsInstances = {workspace.Terrain}

local Kit = {
    Away = CFrame.new(0, -180, 0),
    Glow = "rbxasset://textures/particles/explosion01_implosion_main.dds",
    Smoke = "rbxasset://textures/particles/smoke_main.dds",
    Ray = "rbxasset://textures/particles/fire_alpha.dds"
}

Kit.Make = Make

function Kit.Rest(): ()
    task.wait()
end

function Kit.Block(
    Parent: Instance,
    Size: Vector3,
    Color: Color3,
    Material: Enum.Material?,
    Shape: Enum.PartType?
): Part
    return Make(Instance.new("Part"), Parent, {
        Anchored = true,
        CanCollide = false,
        CanTouch = false,
        CanQuery = false,
        CastShadow = false,
        Shape = Shape or Enum.PartType.Block,
        Size = Size,
        CFrame = Kit.Away,
        Color = Color,
        Material = Material or Enum.Material.SmoothPlastic
    })
end

function Kit.Dot(Parent: Instance): Part
    local Dot: Part = Kit.Block(Parent, Vector3.one, Color3.new())
    Dot.Transparency = 1

    return Dot
end

function Kit.Mesh(Parent: Instance, Name: string, Height: number): MeshPart
    local Model: Instance = ReplicatedStorage:WaitForChild("TelevisionProps"):WaitForChild(Name)
    local Copy: MeshPart = (Model:FindFirstChildWhichIsA("MeshPart") :: MeshPart):Clone()
    Copy.Size *= Height / Copy.Size.Y
    Copy.CastShadow = false
    Copy.CFrame = Kit.Away
    Copy.Parent = Parent

    return Copy
end

function Kit.Emitter(Parent: Instance, Properties: {[string]: any}): ParticleEmitter
    local Emitter: ParticleEmitter = Make(Instance.new("ParticleEmitter"), nil, {
        Texture = Kit.Glow,
        LightInfluence = 0,
        LightEmission = 1,
        Enabled = false
    })

    return Make(Emitter, Parent, Properties)
end

function Kit.Beam(Parent: Instance, Properties: {[string]: any}): (Beam, Attachment, Attachment)
    local Foot: Attachment = Make(Instance.new("Attachment"), Parent, {})
    local Head: Attachment = Make(Instance.new("Attachment"), Parent, {})
    local Beam: Beam = Make(Instance.new("Beam"), nil, {
        Attachment0 = Foot,
        Attachment1 = Head,
        FaceCamera = true,
        LightEmission = 1,
        LightInfluence = 0,
        TextureMode = Enum.TextureMode.Stretch,
        TextureSpeed = 0,
        Segments = 1
    })

    return Make(Beam, Parent, Properties), Foot, Head
end

function Kit.Speaker(Parent: Instance, Id: number, Volume: number, Reach: number, Loops: boolean): Speaker
    local Player: AudioPlayer = Make(Instance.new("AudioPlayer"), Parent, {
        Asset = `rbxassetid://{Id}`,
        Looping = Loops,
        Volume = Volume
    })
    local Emitter: AudioEmitter = Make(Instance.new("AudioEmitter"), Parent, {})
    Emitter:SetDistanceAttenuation({[0] = 1, [Reach * 0.15] = 0.8, [Reach * 0.5] = 0.3, [Reach] = 0})
    Make(Instance.new("Wire"), Parent, {SourceInstance = Player, TargetInstance = Emitter})

    return {Player = Player, Volume = Volume}
end

function Kit.Play(Speaker: Speaker, Speed: number?): ()
    Speaker.Player.PlaybackSpeed = Speed or 1
    Speaker.Player.TimePosition = 0
    Speaker.Player:Play()
end

function Kit.Fade(Speaker: Speaker, Share: number): ()
    local Volume: number = math.round(Speaker.Volume * Share * 100) / 100
    if Speaker.Player.Volume ~= Volume then
        Speaker.Player.Volume = Volume
    end

    if Volume > 0 and not Speaker.Player.IsPlaying then
        Speaker.Player:Play()
    end
end

function Kit.GetGround(X: number, Z: number): Vector3
    local Hit: RaycastResult? = workspace:Raycast(Vector3.new(X, 200, Z), Vector3.new(0, -300, 0), Ground)

    return Hit and Hit.Position or Vector3.new(X, 0, Z)
end

function Kit.GetSky(Side: number, Height: number, Reach: number): Vector3
    return Vector3.new(math.sin(Side) * math.cos(Height), math.sin(Height), -math.cos(Side) * math.cos(Height)) * Reach
end

function Kit.Ease(Value: number): number
    local Alpha: number = math.clamp(Value, 0, 1)

    return Alpha * Alpha * (3 - 2 * Alpha)
end

function Kit.Swell(Elapsed: number, Start: number, End: number, Fade: number): number
    return Kit.Ease((Elapsed - Start) / Fade) * Kit.Ease((End - Elapsed) / Fade)
end

function Kit.Curve(Points: {Vector3}, Share: number): Vector3
    local Place: number = math.clamp(Share, 0, 1) * (#Points - 1)
    local Index: number = math.min(Place // 1, #Points - 2) + 1
    local a: Vector3, b: Vector3 = Points[math.max(Index - 1, 1)], Points[Index]
    local c: Vector3, d: Vector3 = Points[Index + 1], Points[math.min(Index + 2, #Points)]
    local t: number = Place - Index + 1

    return (b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t * t * t) / 2
end

return Kit