--!strict
local Kit = require(script.Parent.Parent.Kit)

type Burst = {
    Glow: ImageLabel,
    Sparks: {ImageLabel},
    Round: number
}

local BurstCount: number = 3
local SparkCount: number = 18
local Length: number = 2.4
local Colors: {Color3} = {
    Color3.fromRGB(255, 206, 110),
    Color3.fromRGB(255, 120, 110),
    Color3.fromRGB(130, 210, 255),
    Color3.fromRGB(150, 240, 160),
    Color3.fromRGB(214, 150, 255)
}

local function Start(Burst: Burst, Round: number, Index: number): ()
    local Dice: Random = Random.new(Round * 7 + Index)
    local Color: Color3 = Colors[Dice:NextInteger(1, #Colors)]
    Burst.Round = Round
    Burst.Glow.Position = UDim2.fromOffset(Dice:NextInteger(700, 1340), Dice:NextInteger(110, 280))
    Burst.Glow.ImageColor3 = Color
    for _, v: ImageLabel in Burst.Sparks do
        v.ImageColor3 = Color:Lerp(Kit.Colors.White, Dice:NextNumber(0, 0.5))
    end
end

local function Draw(Burst: Burst, Moment: number): ()
    local Reach: number, Fall: number = Kit.Rise(Moment / 0.8), Moment * Moment * 90
    local Fade: number = math.clamp((Moment - 0.45) / 0.55, 0, 1)
    Burst.Glow.ImageTransparency = 0.82 + Fade * 0.18
    for Index: number, v: ImageLabel in Burst.Sparks do
        local Angle: number, Far: number = Index * 2.4, (Index % 3 + 2) * 48 * Reach
        v.Position = UDim2.new(0.5, math.cos(Angle) * Far, 0.5, math.sin(Angle) * Far + Fall)
        v.ImageTransparency = Fade
    end
end

return function(Layer: Frame): (Elapsed: number) -> ()
    local Bursts: {Burst} = {}
    for Index = 1, BurstCount do
        local Glow: ImageLabel = Kit.Disc(Layer, 130, Kit.Colors.White, 1, 1)
        Glow.AnchorPoint = Vector2.new(0.5, 0.5)
        local Burst: Burst = {Glow = Glow, Sparks = {}, Round = -1}
        for Number = 1, SparkCount do
            Burst.Sparks[Number] = Kit.Disc(Glow, 13 + Number % 3 * 4, Kit.Colors.White, 1, 2)
            Burst.Sparks[Number].AnchorPoint = Vector2.new(0.5, 0.5)
        end

        Bursts[Index] = Burst
    end

    return function(Elapsed: number)
        for Index: number, v: Burst in Bursts do
            local Beat: number = Elapsed / Length + Index / BurstCount
            local Round: number = Beat // 1
            if v.Round ~= Round then
                Start(v, Round, Index)
            end

            Draw(v, Beat - Round)
        end
    end
end