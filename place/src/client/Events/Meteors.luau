--!strict
local Kit = require(script.Parent.Kit)
local Types = require(script.Parent.Types)

type Trail = {
    Beam: Beam,
    Foot: Attachment,
    Head: Attachment,
    Glow: Beam,
    Low: Attachment,
    High: Attachment,
    Number: number
}
type Star = {
    Time: number,
    Length: number,
    From: Vector3,
    To: Vector3,
    Width: number
}

local Reach: number = 430
local TrailCount: number = 9
local Radiant: Vector2 = Vector2.new(0.55, 1.02)
local EastShare: number = 0.16
local Tail: number = 0.6
local GlowSize: number = 2.3
local Shades: {Color3} = {
    Color3.fromRGB(255, 252, 240),
    Color3.fromRGB(180, 225, 255),
    Color3.fromRGB(255, 226, 170),
    Color3.fromRGB(190, 255, 220)
}

local Meteors = {}

local function NewStar(Dice: Random, Time: number): Star
    local East: boolean = Dice:NextNumber() < EastShare
    local Side: number = East and Dice:NextNumber(1.25, 1.9) or Dice:NextNumber(-0.85, 0.7)
    local Start: Vector2 = Vector2.new(Side, Dice:NextNumber(0.28, 0.46))
    local Way: Vector2 = East and Vector2.new(0.4, -0.3) or (Start - Radiant).Unit
    local End: Vector2 = Start + Way.Unit * Dice:NextNumber(0.24, 0.42)

    return {
        Time = Time,
        Length = Dice:NextNumber(1, 1.8),
        From = Kit.GetSky(Start.X, Start.Y, Reach),
        To = Kit.GetSky(End.X, End.Y, Reach),
        Width = Dice:NextNumber(1.5, 3)
    }
end

local function NewStars(Dice: Random, Length: number): {Star}
    local Stars: {Star}, Time: number = {}, 1
    while Time < Length - 3 do
        table.insert(Stars, NewStar(Dice, Time))
        Time += Dice:NextNumber(0.25, 0.8)
    end

    table.insert(Stars, {
        Time = Length * 0.55,
        Length = 4.2,
        From = Kit.GetSky(0.78, 0.42, Reach),
        To = Kit.GetSky(-0.8, 0.2, Reach),
        Width = 5
    })
    table.sort(Stars, function(a: Star, b: Star)
        return a.Time < b.Time
    end)

    return Stars
end

local function Move(Trail: Trail, Star: Star, Elapsed: number): ()
    local Age: number = (Elapsed - Star.Time) / Star.Length
    local Shown: boolean = Age > 0 and Age < 1 + Tail
    if Trail.Beam.Enabled ~= Shown then
        Trail.Beam.Enabled, Trail.Glow.Enabled = Shown, Shown
    end

    if Shown then
        local Point: Vector3 = Star.From:Lerp(Star.To, math.min(Age, 1))
        local Size: number = Star.Width * GlowSize * math.min(Age * 5, 1) * math.clamp((1 + Tail - Age) / Tail, 0, 1)
        Trail.Head.Position = Point
        Trail.Foot.Position = Star.From:Lerp(Star.To, math.clamp(Age - Tail, 0, 1))
        Trail.Low.Position, Trail.High.Position = Point - Vector3.new(0, Size, 0), Point + Vector3.new(0, Size, 0)
    end
end

local function Give(Trail: Trail, Star: Star, Number: number): ()
    Trail.Number = Number
    Trail.Beam.Width1, Trail.Beam.Width0 = Star.Width, Star.Width * 0.1
    Trail.Glow.Width0, Trail.Glow.Width1 = Star.Width * GlowSize * 2, Star.Width * GlowSize * 2
    Trail.Beam.Color = ColorSequence.new(Shades[Number % #Shades + 1], Shades[1])
end

local function NewTrail(Home: Part): Trail
    local Beam: Beam, Foot: Attachment, Head: Attachment = Kit.Beam(Home, {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.85, 0.4),
            NumberSequenceKeypoint.new(1, 0)
        }),
        Brightness = 4,
        Segments = 6,
        Enabled = false
    })
    local Glow: Beam, Low: Attachment, High: Attachment = Kit.Beam(Home, {
        Texture = Kit.Glow,
        Transparency = NumberSequence.new(0),
        Brightness = 3,
        ZOffset = 1,
        Enabled = false
    })

    return {Beam = Beam, Foot = Foot, Head = Head, Glow = Glow, Low = Low, High = High, Number = 0}
end

function Meteors.New(Stage: Types.Stage): Types.Act
    local Home: Part, Trails: {Trail} = Kit.Dot(Stage.Folder), {}
    Home.CFrame = CFrame.identity
    for Index = 1, TrailCount do
        Trails[Index] = NewTrail(Home)
    end

    local Stars: {Star}, Next: number = NewStars(Stage.Dice, Stage.Length), 1

    return {
        Draw = function(Elapsed: number)
            while Stars[Next] and Stars[Next].Time <= Elapsed do
                Give(Trails[Next % TrailCount + 1], Stars[Next], Next)
                Next += 1
            end

            for _, v: Trail in Trails do
                if v.Number > 0 then
                    Move(v, Stars[v.Number], Elapsed)
                end
            end
        end
    }
end

return Meteors