--!strict
local Kit = require(script.Parent.Kit)
local Lamps = require(script.Parent.Lamps)
local Types = require(script.Parent.Types)

type Shell = {
    Home: Part,
    Sparks: ParticleEmitter,
    Glitter: ParticleEmitter,
    Flash: ParticleEmitter,
    Light: PointLight
}
type Rocket = {
    Time: number,
    From: Vector3,
    To: Vector3,
    Color: Color3,
    Size: number,
    Burst: boolean
}
type Show = {
    Shells: {Shell},
    Rockets: {Rocket},
    Tail: ParticleEmitter,
    Boom: Kit.Speaker,
    Crackle: Kit.Speaker,
    Share: number,
    Next: number
}

local ShellCount: number = 5
local FlyTime: number = 1.25
local GlowTime: number = 1.7
local BoomId: number, CrackleId: number = 9119377608, 9114447104
local Colors: {Color3} = {
    Color3.fromRGB(255, 196, 96),
    Color3.fromRGB(255, 92, 84),
    Color3.fromRGB(96, 190, 255),
    Color3.fromRGB(120, 236, 140),
    Color3.fromRGB(206, 130, 255),
    Color3.fromRGB(255, 240, 214)
}

local Fireworks = {}

local function NewRockets(Stage: Types.Stage): {Rocket}
    local Dice: Random, Rockets: {Rocket}, Time: number = Stage.Dice, {}, 0.6

    local function Add(Moment: number, X: number, Height: number, Color: Color3, Size: number): ()
        local From: Vector3 = Vector3.new(X * 0.5 + 6, 0, Dice:NextNumber(-170, -205))
        table.insert(Rockets, {
            Time = Moment,
            From = From,
            To = Vector3.new(X, Height, From.Z - Dice:NextNumber(0, 24)),
            Color = Color,
            Size = Size,
            Burst = false
        })
    end

    while Time < Stage.Length - 13 do
        Add(
            Time,
            Dice:NextNumber(-66, 84),
            Dice:NextNumber(38, 72),
            Colors[Dice:NextInteger(1, #Colors)],
            Dice:NextNumber(0.75, 1.15)
        )
        Time += Dice:NextNumber(1.1, 1.9)
    end

    for Index = 0, 4 do
        Add(Stage.Length - 12.4 + Index * 0.75, -56 + Index * 32, 46 + Index % 2 * 14, Colors[Index + 1], 1)
    end

    Add(Stage.Length - 7.4, 12, 66, Colors[1], 1.9)

    return Rockets
end

local function NewShell(Stage: Types.Stage): Shell
    local Home: Part = Kit.Dot(Stage.Folder)

    return {
        Home = Home,
        Sparks = Kit.Emitter(Home, {
            Shape = Enum.ParticleEmitterShape.Sphere,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.6, 0.15),
                NumberSequenceKeypoint.new(1, 1)
            }),
            Drag = 1.7,
            Acceleration = Vector3.new(0, -7, 0),
            Brightness = 2.4
        }),
        Glitter = Kit.Emitter(Home, {
            Shape = Enum.ParticleEmitterShape.Sphere,
            Color = ColorSequence.new(Color3.fromRGB(255, 236, 190)),
            Size = NumberSequence.new(1.6, 0),
            Transparency = NumberSequence.new(0.1, 1),
            Lifetime = NumberRange.new(1.8, 3),
            Drag = 1.4,
            Acceleration = Vector3.new(0, -9, 0),
            Brightness = 3
        }),
        Flash = Kit.Emitter(Home, {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.25, 0.72),
                NumberSequenceKeypoint.new(1, 1)
            }),
            Lifetime = NumberRange.new(1.3),
            Speed = NumberRange.new(0),
            Brightness = 1.6
        }),
        Light = Kit.Make(Instance.new("PointLight"), Home, {Range = 60, Brightness = 0, Shadows = false})
    }
end

local function Explode(Shell: Shell, Rocket: Rocket, Share: number): ()
    local Speed: number = 54 * Rocket.Size
    Shell.Sparks.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Rocket.Color:Lerp(Color3.new(1, 1, 1), 0.45)),
        ColorSequenceKeypoint.new(0.25, Rocket.Color),
        ColorSequenceKeypoint.new(1, Rocket.Color:Lerp(Color3.new(), 0.35))
    })
    Shell.Sparks.Size = NumberSequence.new(3 * Rocket.Size, 0.8)
    Shell.Flash.Color = ColorSequence.new(Rocket.Color)
    Shell.Flash.Size = NumberSequence.new(30 * Rocket.Size, 70 * Rocket.Size)
    Shell.Flash:Emit(1)
    Shell.Sparks.Speed = NumberRange.new(Speed * 0.88, Speed)
    Shell.Sparks.Lifetime = NumberRange.new(1.5 + Rocket.Size * 0.4, 2.1 + Rocket.Size * 0.7)
    Shell.Glitter.Speed = NumberRange.new(Speed * 0.2, Speed * 0.75)
    Shell.Light.Color = Rocket.Color
    Shell.Sparks:Emit(math.round(96 * Rocket.Size * math.max(Share, 0.5)))
    Shell.Glitter:Emit(math.round(34 * Rocket.Size * Share))
end

local function Fly(Shell: Shell, Rocket: Rocket, Age: number): ()
    local Share: number = math.min(Age / FlyTime, 1)
    local Point: Vector3 = Rocket.From:Lerp(Rocket.To, 1 - (1 - Share) ^ 1.7)
    Shell.Home.CFrame = CFrame.new(Point + Vector3.new(math.sin(Age * 13) * (1 - Share), 0, 0))
end

local function GetGlow(Age: number): number
    return Age < 0.3 and Kit.Ease(Age / 0.3) or 1 - Kit.Ease((Age - 0.3) / (GlowTime - 0.3))
end

local function AddTail(Stage: Types.Stage): ParticleEmitter
    return Kit.Emitter(Kit.Dot(Stage.Folder), {
        Color = ColorSequence.new(Color3.fromRGB(255, 220, 160), Color3.fromRGB(255, 130, 60)),
        Size = NumberSequence.new(2, 0.3),
        Transparency = NumberSequence.new(0.2, 1),
        Lifetime = NumberRange.new(0.5, 1),
        Speed = NumberRange.new(1, 3),
        EmissionDirection = Enum.NormalId.Bottom,
        Rate = 60 * Stage.Share,
        Brightness = 4
    })
end

local function NewShow(Stage: Types.Stage): Show
    local Voice: Part = Kit.Dot(Stage.Folder)
    Voice.CFrame = CFrame.new(10, 30, -120)
    local Show: Show = {
        Shells = {},
        Rockets = NewRockets(Stage),
        Tail = AddTail(Stage),
        Boom = Kit.Speaker(Voice, BoomId, 0.5, 260, false),
        Crackle = Kit.Speaker(Voice, CrackleId, 0.16, 260, false),
        Share = Stage.Share,
        Next = 1
    }
    for Index = 1, ShellCount do
        Show.Shells[Index] = NewShell(Stage)
    end

    return Show
end

local function Step(Show: Show, Index: number, Elapsed: number): number
    local Rocket: Rocket, Shell: Shell = Show.Rockets[Index], Show.Shells[Index % ShellCount + 1]
    local Age: number = Elapsed - Rocket.Time
    if Age < FlyTime then
        Fly(Shell, Rocket, Age)
        if Show.Tail.Parent ~= Shell.Home then
            Show.Tail.Parent = Shell.Home
        end

        return 0
    end

    if not Rocket.Burst then
        Rocket.Burst = true
        Shell.Home.CFrame = CFrame.new(Rocket.To)
        if Age < FlyTime + 0.3 then
            Explode(Shell, Rocket, Show.Share)
            Kit.Play(Show.Boom, 0.8 + Index % 4 * 0.08)
            if Index % 4 == 0 then
                Kit.Play(Show.Crackle)
            end
        end
    end

    local Glow: number = GetGlow(Age - FlyTime)
    Shell.Light.Brightness = Glow * 7 * Rocket.Size

    return Glow
end

function Fireworks.New(Stage: Types.Stage): Types.Act
    local Show: Show = NewShow(Stage)
    Lamps.Load()

    return {
        Draw = function(Elapsed: number)
            local Flying: boolean, Best: number, Color: Color3 = false, 0, Colors[1]
            for Index = Show.Next, #Show.Rockets do
                local Rocket: Rocket = Show.Rockets[Index]
                if Rocket.Time > Elapsed then
                    break
                end

                local Glow: number = Step(Show, Index, Elapsed)
                Flying = Flying or Elapsed - Rocket.Time < FlyTime
                if Glow > Best then
                    Best, Color = Glow, Rocket.Color
                end

                if Elapsed - Rocket.Time > FlyTime + GlowTime then
                    Show.Next = Index + 1
                end
            end

            Show.Tail.Enabled = Flying
            Lamps.Shine(Color, Best * 0.6, 1.3)
        end,
        Stop = Lamps.Restore
    }
end

return Fireworks