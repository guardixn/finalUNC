--!strict
local Kit = require(script.Parent.Parent.Kit)

type Streak = {
    Object: Frame,
    Y: number,
    Phase: number,
    Speed: number
}

local Count: number = 34

return function(Layer: Frame): (Elapsed: number) -> ()
    local Veil: Frame = Kit.Frame(Layer, 0, 0, Kit.Width, Kit.Height, Color3.fromRGB(214, 224, 244), 1)
    local Dice: Random, Streaks: {Streak} = Random.new(3), {}
    for Index = 1, Count do
        local Depth: number = Dice:NextNumber(0.4, 1)
        local Object: Frame = Kit.Frame(Layer, 0, 0, 150 * Depth, 7 * Depth, Kit.Colors.White, 2)
        Object.Rotation = 9
        Object.BackgroundTransparency = 0.75 - Depth * 0.5
        Kit.Round(Object, 3)
        Streaks[Index] = {
            Object = Object,
            Y = Dice:NextNumber(-60, 620),
            Phase = Dice:NextNumber(),
            Speed = 0.7 + Depth * 0.9
        }
    end

    return function(Elapsed: number)
        Veil.BackgroundTransparency = 0.62 + math.sin(Elapsed * 0.5) * 0.12
        for _, v: Streak in Streaks do
            local Way: number = (v.Phase + Elapsed * v.Speed) % 1
            Kit.Move(v.Object, Way * (Kit.Width + 300) - 200, v.Y + Way * 220)
        end
    end
end