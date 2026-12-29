--!strict
local Kit = require(script.Parent.Kit)
local Types = require(script.Parent.Types)

type Walker = {
    Parts: {BasePart},
    Offsets: {CFrame},
    Lead: number,
    Height: number,
    Pace: number,
    Phase: number,
    Small: boolean,
    Light: PointLight?
}

local Route: {Vector2} = {
    Vector2.new(78, -60),
    Vector2.new(60, -61),
    Vector2.new(44, -61.5),
    Vector2.new(28, -61),
    Vector2.new(14, -62.5),
    Vector2.new(0, -63),
    Vector2.new(-14, -64),
    Vector2.new(-27, -65),
    Vector2.new(-34, -74),
    Vector2.new(-40, -90),
    Vector2.new(-46, -108)
}
local Heights: {number} = {7.4, 6, 6.8, 5.6, 7, 5.2, 3.6}
local Gap: number = 7.6
local WaveStart: number, WaveEnd: number = 29, 35
local Flame: Color3 = Color3.fromRGB(255, 112, 40)
local Iron: Color3, Wood: Color3 = Color3.fromRGB(34, 32, 36), Color3.fromRGB(92, 62, 42)
local MusicId: number = 9043210026

local Parade = {}

local function GetRoute(): ({Vector3}, number)
    local Points: {Vector3}, Length: number = {}, 0
    for Index: number, v: Vector2 in Route do
        Points[Index] = Kit.GetGround(v.X, v.Y)
        if Index > 1 then
            Length += (Points[Index] - Points[Index - 1]).Magnitude
        end
    end

    return Points, Length
end

local function Add(Walker: Walker, Part: BasePart, Offset: CFrame): ()
    table.insert(Walker.Parts, Part)
    table.insert(Walker.Offsets, Offset)
end

local function AddLantern(Folder: Folder, Walker: Walker, Lamp: CFrame, Size: number): Part
    local Fire: Part = Kit.Block(Folder, Vector3.new(0.62, 0.86, 0.62) * Size, Flame, Enum.Material.Neon)
    Add(Walker, Fire, Lamp)
    for Corner = 0, 3 do
        local Rod: Part = Kit.Block(Folder, Vector3.new(0.1, 1.2, 0.1) * Size, Iron, Enum.Material.Metal)
        Add(Walker, Rod, Lamp * CFrame.Angles(0, Corner * math.pi / 2, 0) * CFrame.new(0.43 * Size, 0, 0.43 * Size))
    end

    for _, Side: number in {-1, 1} do
        local Lid: Part = Kit.Block(Folder, Vector3.new(1.05, 0.18, 1.05) * Size, Iron, Enum.Material.Metal)
        Add(Walker, Lid, Lamp * CFrame.new(0, Side * 0.62 * Size, 0))
    end

    return Fire
end

local function NewWalker(Stage: Types.Stage, Index: number, Height: number): Walker
    local Folder: Folder, Scale: number, Small: boolean = Stage.Folder, Height / 7, Index == #Heights
    local Walker: Walker = {
        Parts = {},
        Offsets = {},
        Lead = -(Index - 1) * Gap - (Small and 5 or 0),
        Height = Height,
        Pace = Small and 9 or 5.4 + Index % 3 * 0.3,
        Phase = Index * 1.9,
        Small = Small,
        Light = nil
    }

    local Hand: CFrame = CFrame.new(2.9 * Scale, 0.9 * Scale, -1.6 * Scale)
    local Lamp: CFrame = Hand * CFrame.new(0, (Small and 1.4 or 2.6) * Scale, -1.7 * Scale)
    local Stick: Part = Kit.Block(Folder, Vector3.new(0.18, 5.4 * Scale, 0.18), Wood, Enum.Material.Wood)
    Add(Walker, Kit.Mesh(Folder, "YardSnowman", Height), CFrame.identity)
    Add(Walker, Stick, Hand * CFrame.Angles(-0.42, 0, 0))

    local Fire: Part = AddLantern(Folder, Walker, Lamp, Small and 1.35 or 1)
    if Index % 2 == 1 then
        Walker.Light = Kit.Make(Instance.new("PointLight"), Fire, {
            Color = Color3.fromRGB(255, 170, 90),
            Brightness = 1.7,
            Range = 20,
            Shadows = false
        })
    end

    return Walker
end

local function GetWay(Walker: Walker, Elapsed: number, Speed: number): (number, number)
    if not Walker.Small then
        return math.max(Elapsed * Speed + Walker.Lead, 0), 0
    end

    local Rest: number = math.clamp(Elapsed - WaveStart, 0, WaveEnd - WaveStart)
    local Hurry: number = Kit.Ease((Elapsed - WaveEnd) / 8) * Rest

    return math.max((Elapsed - Rest + Hurry) * Speed + Walker.Lead, 0), Kit.Swell(Elapsed, WaveStart, WaveEnd, 0.8)
end

local function GetBody(Walker: Walker, Points: {Vector3}, Share: number, Wave: number, Beat: number): CFrame
    local Point: Vector3, Next: Vector3 = Kit.Curve(Points, Share), Kit.Curve(Points, Share + 0.02)
    local Facing: CFrame = CFrame.lookAlong(Point, ((Next - Point) * Vector3.new(1, 0, 1)).Unit)
    if Wave > 0 then
        Facing = Facing:Lerp(CFrame.lookAlong(Point, Vector3.zAxis), Wave)
    end

    return Facing
        * CFrame.new(0, Walker.Height * 0.47 + math.abs(math.sin(Beat)) * 0.55, 0)
        * CFrame.Angles(0, 0, math.sin(Beat) * (0.085 + Wave * 0.12))
end

function Parade.New(Stage: Types.Stage): Types.Act
    local Points: {Vector3}, Length: number = GetRoute()
    local Walkers: {Walker}, Parts: {BasePart}, Places: {CFrame} = {}, {}, {}
    for Index: number, v: number in Heights do
        Walkers[Index] = NewWalker(Stage, Index, v)
        table.move(Walkers[Index].Parts, 1, #Walkers[Index].Parts, #Parts + 1, Parts)
        Kit.Rest()
    end

    local Music: Kit.Speaker = Kit.Speaker(Walkers[4].Parts[1], MusicId, 0.4, 150, true)
    local Speed: number = (Length + #Heights * Gap + 6) / (Stage.Length - 1)

    return {
        Draw = function(Elapsed: number)
            local First: number = 0
            Kit.Fade(Music, Kit.Swell(Elapsed, 0, Stage.Length, 6))
            for Number: number, v: Walker in Walkers do
                local Way: number, Wave: number = GetWay(v, Elapsed, Speed)
                local Body: CFrame = GetBody(v, Points, Way / Length, Wave, Elapsed * v.Pace + v.Phase)
                for Index: number, Offset: CFrame in v.Offsets do
                    Places[First + Index] = Body * Offset
                end

                First += #v.Parts
                if v.Light then
                    v.Light.Brightness = 1.7 + math.noise(Elapsed * 2.4, Number) * 0.7
                end
            end

            workspace:BulkMoveTo(Parts, Places, Enum.BulkMoveMode.FireCFrameChanged)
        end
    }
end

return Parade