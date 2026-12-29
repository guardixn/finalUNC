--!strict
local Kit = require(script.Parent.Kit)
local Types = require(script.Parent.Types)

type Key = {
    Time: number,
    X: number,
    Z: number,
    Yaw: number
}

local Deck: number = 3.6
local Height: number = 9.2
local StepSpeed: number = 6.4
local PopTime: number = 35
local Keys: {Key} = {
    {Time = 0, X = -31, Z = -35.6, Yaw = -90},
    {Time = 7, X = -6, Z = -35.8, Yaw = -90},
    {Time = 10, X = 6, Z = -35.6, Yaw = -100},
    {Time = 13, X = 14, Z = -34.4, Yaw = -165},
    {Time = 15, X = 14.2, Z = -32.1, Yaw = 180},
    {Time = PopTime, X = 14.2, Z = -32.1, Yaw = 180},
    {Time = PopTime + 0.7, X = 14.6, Z = -34.8, Yaw = 170},
    {Time = PopTime + 2.4, X = 16, Z = -35.4, Yaw = 262},
    {Time = PopTime + 9, X = 47, Z = -35.8, Yaw = 270}
}
local KnockId: number = 9125965109

local Deer = {}

local function Find(Elapsed: number): (Vector3, number, number)
    local Index: number = 1
    while Index < #Keys - 1 and Keys[Index + 1].Time <= Elapsed do
        Index += 1
    end

    local From: Key, To: Key = Keys[Index], Keys[Index + 1]
    local Share: number = math.clamp((Elapsed - From.Time) / (To.Time - From.Time), 0, 1)
    local Point: Vector3 = Vector3.new(From.X, Deck, From.Z):Lerp(Vector3.new(To.X, Deck, To.Z), Share)
    local Pace: number = (Vector2.new(To.X - From.X, To.Z - From.Z)).Magnitude / (To.Time - From.Time)

    return Point, math.rad(From.Yaw + (To.Yaw - From.Yaw) * Kit.Ease(Share)), Pace
end

local function AddFog(Folder: Instance): Decal
    local Glass: Part = Kit.Block(Folder, Vector3.new(4.4, 3.4, 0.05), Color3.new(1, 1, 1))
    Glass.Transparency = 1
    Glass.CFrame = CFrame.new(14.2, 9.7, -27.75)

    return Kit.Make(Instance.new("Decal"), Glass, {
        Face = Enum.NormalId.Back,
        Texture = Kit.Glow,
        Color3 = Color3.fromRGB(226, 236, 255),
        Transparency = 1
    })
end

function Deer.New(Stage: Types.Stage): Types.Act
    local Body: MeshPart, Fog: Decal = Kit.Mesh(Stage.Folder, "Deer", Height), AddFog(Stage.Folder)
    local Steps: Kit.Speaker = Kit.Speaker(Body, KnockId, 0.35, 60, false)
    local Lamp: Attachment = Kit.Make(Instance.new("Attachment"), Body, {Position = Vector3.new(0, 3.4, -7)})
    Kit.Make(Instance.new("PointLight"), Lamp, {
        Color = Color3.fromRGB(255, 200, 150),
        Range = 13,
        Brightness = 1.4,
        Shadows = false
    })
    local LastStep: number, Mist: number = 0, 0

    return {
        Draw = function(Elapsed: number, DeltaTime: number)
            local Point: Vector3, Yaw: number, Pace: number = Find(Elapsed)
            local Walk: number = math.min(Pace / 3.4, 1.5)
            local Beat: number = Elapsed * StepSpeed * (Pace > 4 and 1.5 or 1)
            local Still: number = Kit.Swell(Elapsed, 14.6, PopTime, 1)
            local LookX: number = math.noise(Elapsed * 0.35, 2) * 0.55 * Still
            local LookY: number = math.noise(Elapsed * 0.45, 7) * 0.22 * Still - 0.05 * Still
            Body.CFrame = CFrame.new(Point)
                * CFrame.Angles(0, Yaw + LookX, 0)
                * CFrame.new(0, Height / 2 + math.abs(math.sin(Beat)) * 0.42 * Walk, 0)
                * CFrame.Angles(math.sin(Beat * 2) * 0.03 * Walk + LookY, 0, math.sin(Beat) * 0.035 * Walk)

            local Breath: number = Still * (0.55 + 0.45 * math.sin(Elapsed * 2.1))
            Mist += (Breath - Mist) * math.min(DeltaTime * (Breath > Mist and 3 or 0.35), 1)
            Fog.Transparency = 1 - Mist * 0.62
            if Walk > 0.3 and Beat // math.pi ~= LastStep then
                LastStep = Beat // math.pi
                Kit.Play(Steps, 1.5 + LastStep % 3 * 0.12)
            end
        end
    }
end

return Deer