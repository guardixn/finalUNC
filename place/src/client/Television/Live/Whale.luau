--!strict
local Kit = require(script.Parent.Parent.Kit)

local Count: number = 34
local Length: number = 760
local Tall: number = 190
local Low: Color3, High: Color3 = Color3.fromRGB(110, 255, 214), Color3.fromRGB(150, 130, 255)

local function GetWidth(Share: number): (number, number)
    if Share > 0.86 then
        return 0.12 + (Share - 0.86) * 5.2, 0
    end

    local Body: number = math.sin(math.min(Share / 0.8, 1) ^ 0.62 * math.pi) ^ 0.8

    return math.max(Body, 0.1), Body * 0.16
end

return function(Layer: Frame): (Elapsed: number) -> ()
    local Group: Frame = Kit.Frame(Layer, 0, 0, 0, 0, nil, 1)
    local Bars: {Frame} = {}
    for Index = 1, Count do
        local Width: number = GetWidth((Index - 0.5) / Count)
        local Bar: Frame = Kit.Frame(Group, 0, 0, Length / Count + 7, Tall * Width, Kit.Colors.White, 1)
        Bar.AnchorPoint = Vector2.new(0.5, 0.5)
        Kit.Round(Bar, 12)
        Kit.Make(Instance.new("UIGradient"), Bar, {
            Rotation = 90,
            Color = ColorSequence.new(High, Low),
            Transparency = NumberSequence.new(0.3, 0.66)
        })
        Bars[Index] = Bar
    end

    local Eye: ImageLabel = Kit.Disc(Group, 13, Kit.Colors.White, 0, 3)

    return function(Elapsed: number)
        Kit.Move(Group, Kit.Width - 200 - Elapsed * 15, 220 + math.sin(Elapsed * 0.4) * 34)
        for Index: number, v: Frame in Bars do
            local Share: number = (Index - 0.5) / Count
            local _, Belly: number = GetWidth(Share)
            local Wave: number = math.sin(Elapsed * 1.5 - Share * 5) * 40 * Share * Share
            Kit.Move(v, Share * Length, Wave + Belly * Tall)
        end

        Eye.Position = UDim2.fromOffset(Length * 0.13, 18)
    end
end