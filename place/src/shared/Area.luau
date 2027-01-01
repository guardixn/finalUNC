--!strict
-- Where players can be: the big cabin, and everything inside of this line on the ground (X and Z)
local Border: {Vector2} = {
    Vector2.new(-41, -27), Vector2.new(-41, -62), Vector2.new(-38, -71), Vector2.new(-33, -78),
    Vector2.new(-26, -84), Vector2.new(-39, -96), Vector2.new(-58, -100), Vector2.new(-70, -114),
    Vector2.new(-72, -133), Vector2.new(-80, -147), Vector2.new(-90, -162), Vector2.new(-94, -180),
    Vector2.new(-87, -197), Vector2.new(-75, -211), Vector2.new(-74, -228), Vector2.new(-65, -243),
    Vector2.new(-52, -254), Vector2.new(-42, -270), Vector2.new(-25, -275), Vector2.new(-8, -281),
    Vector2.new(10, -278), Vector2.new(27, -277), Vector2.new(46, -279), Vector2.new(49, -291),
    Vector2.new(47, -303), Vector2.new(51, -316), Vector2.new(61, -323), Vector2.new(75, -325),
    Vector2.new(88, -318), Vector2.new(95, -305), Vector2.new(94, -291), Vector2.new(86, -278),
    Vector2.new(76, -266), Vector2.new(72, -254), Vector2.new(82, -240), Vector2.new(90, -226),
    Vector2.new(99, -212), Vector2.new(107, -197), Vector2.new(104, -180), Vector2.new(106, -163),
    Vector2.new(100, -147), Vector2.new(96, -130), Vector2.new(87, -115), Vector2.new(74, -104),
    Vector2.new(59, -95), Vector2.new(64, -84), Vector2.new(62, -74), Vector2.new(58, -62),
    Vector2.new(53, -50), Vector2.new(42, -44), Vector2.new(41, -27)
}
local CabinLow: Vector3 = Vector3.new(-41, 2, -27)
local CabinHigh: Vector3 = Vector3.new(41, 44, 27)
local Bottom: number, Top: number = -12, 60

local Area = {
    Border = Border,
    Bottom = Bottom,
    Top = Top
}

function Area.IsIndoors(Position: Vector3): boolean
    return Position:Max(CabinLow) == Position and Position:Min(CabinHigh) == Position
end

-- Negative inside of the border, positive outside
function Area.GetGap(X: number, Z: number): number
    local Inside: boolean, Gap: number = false, math.huge
    local Point: Vector2, Last: Vector2 = Vector2.new(X, Z), Border[#Border]
    for _, v: Vector2 in Border do
        local Line: Vector2 = v - Last
        local Share: number = math.clamp((Point - Last):Dot(Line) / Line:Dot(Line), 0, 1)
        Gap = math.min(Gap, (Point - Last - Line * Share).Magnitude)
        if (v.Y > Z) ~= (Last.Y > Z) and X < v.X + (Z - v.Y) / (Last.Y - v.Y) * (Last.X - v.X) then
            Inside = not Inside
        end

        Last = v
    end

    return Inside and -Gap or Gap
end

function Area.IsInside(Position: Vector3, Slack: number): boolean
    if Area.IsIndoors(Position) then
        return true
    end

    return Position.Y > Bottom and Position.Y < Top and Area.GetGap(Position.X, Position.Z) < Slack
end

return Area
