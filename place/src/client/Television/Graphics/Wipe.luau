--!strict
local Kit = require(script.Parent.Parent.Kit)

export type Wipe = {
    Bars: {Frame},
    Flake: Frame
}

local Length: number = 0.55
local Colors: {Color3} = {Kit.Colors.Ice, Kit.Colors.Red, Kit.Colors.Navy}

local Wipe = {}

function Wipe.New(Parent: Instance): Wipe
    local Bars: {Frame} = {}
    for Index: number, v: Color3 in Colors do
        Bars[Index] = Kit.Make(Instance.new("Frame"), Parent, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(2300 - Index * 130, 1500),
            Rotation = 14,
            BackgroundColor3 = v,
            Visible = false,
            ZIndex = 8 + Index
        })
    end

    local Flake: Frame = Kit.Flake(Bars[#Bars], 0, 0, 380, Kit.Colors.White, 2)
    Flake.Position = UDim2.fromScale(0.5, 0.5)

    return {Bars = Bars, Flake = Flake}
end

function Wipe.Draw(Self: Wipe, Moment: number): ()
    local Shown: boolean = math.abs(Moment) < Length
    local Phase: number = Moment / Length
    local Shift: number = math.sign(Phase) * math.abs(Phase) ^ 2.2
    for _, v: Frame in Self.Bars do
        if Kit.Show(v, Shown) then
            v.Position = UDim2.fromOffset(Kit.Width / 2 + Shift * 2150, Kit.Height / 2)
        end
    end

    if Shown then
        Self.Flake.Rotation = Moment * 260
    end
end

return Wipe