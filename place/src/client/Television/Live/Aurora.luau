--!strict
local Kit = require(script.Parent.Parent.Kit)

type Curtain = {
    Object: Frame,
    X: number
}

local Count: number = 22
local Low: Color3, High: Color3 = Color3.fromRGB(80, 255, 150), Color3.fromRGB(170, 90, 255)

return function(Layer: Frame): (Elapsed: number) -> ()
    local Curtains: {Curtain} = {}
    for Index = 1, Count do
        local Object: Frame = Kit.Frame(Layer, 0, 0, 196, 460, Kit.Colors.White, 1)
        Object.AnchorPoint = Vector2.new(0.5, 0.5)
        Kit.Make(Instance.new("UIGradient"), Object, {
            Rotation = 90,
            Color = ColorSequence.new(High, Low),
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.6, 0.78),
                NumberSequenceKeypoint.new(0.9, 0.86),
                NumberSequenceKeypoint.new(1, 1)
            })
        })
        Curtains[Index] = {Object = Object, X = (Index - 0.5) / Count * Kit.Width}
    end

    return function(Elapsed: number)
        local Rise: number = Kit.Ease(Elapsed / 4)
        for Index: number, v: Curtain in Curtains do
            local Wave: number = math.sin(Elapsed * 0.7 + Index * 0.9)
            Kit.Move(v.Object, v.X + Wave * 46, 60 + math.sin(Elapsed * 0.5 + Index * 0.6) * 44 + (1 - Rise) * -420)
        end
    end
end