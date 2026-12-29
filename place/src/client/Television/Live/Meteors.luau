--!strict
local Kit = require(script.Parent.Parent.Kit)

type Streak = {
    Object: Frame,
    X: number,
    Y: number,
    Phase: number
}

local Count: number = 8
local Shown: number = 0.3
local Travel: number = 520
local Lean: number = 0.42

return function(Layer: Frame): (Elapsed: number) -> ()
    local Dice: Random, Streaks: {Streak} = Random.new(8), {}
    for Index = 1, Count do
        local Object: Frame = Kit.Frame(Layer, 0, 0, Dice:NextInteger(200, 340), 6, Color3.fromRGB(255, 248, 226), 1)
        Object.AnchorPoint = Vector2.new(0, 0.5)
        Object.Rotation = -math.deg(math.atan(Lean))
        Kit.Fade(Object, 0, 1, 0)
        Kit.Round(Object, 3)
        Streaks[Index] =
            {Object = Object, X = Dice:NextNumber(820, 1560), Y = Dice:NextNumber(-60, 190), Phase = Index / Count}
    end

    return function(Elapsed: number)
        for Index: number, v: Streak in Streaks do
            local Moment: number = (Elapsed * 0.3 + v.Phase) % 1 / Shown
            if Kit.Show(v.Object, Moment < 1) then
                Kit.Move(v.Object, v.X - Moment * Travel, v.Y + Moment * Travel * Lean + Index % 2 * 30)
            end
        end
    end
end