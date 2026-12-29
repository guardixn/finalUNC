--!strict
local Kit = require(script.Parent.Kit)
local Snowmen = require(script.Parent.Parent.Surprises:WaitForChild("Snowmen"))
local Types = require(script.Parent.Types)

type Fighter = {
    Part: BasePart,
    Home: CFrame,
    Post: Vector3,
    Side: number,
    Height: number,
    Throw: number,
    Hurt: number
}
type Throw = {
    Time: number,
    By: number,
    Hits: boolean,
    To: Vector3,
    Done: boolean
}
type Fight = {
    Fighters: {Fighter},
    Throws: {Throw},
    Walls: {{Part}},
    Balls: {Part},
    Giant: Part,
    Splat: {Part},
    Spot: Part,
    Puff: ParticleEmitter,
    Share: number,
    Hit: Kit.Speaker,
    BigHit: Kit.Speaker,
    Landed: boolean
}

local WalkTime: number = 5
local FlyTime: number = 1.15
local BallCount: number = 3
local Big: {number} = {31, 38.6, 40.4}
local WindowTime: number = 22
local Glass: Vector3 = Vector3.new(14.6, 11.5, -28)
local Clumps: {Vector3} = {
    Vector3.new(0, 0, 1.7),
    Vector3.new(0.55, 0.42, 1.2),
    Vector3.new(-0.62, 0.2, 1.1),
    Vector3.new(0.3, -0.62, 1),
    Vector3.new(-0.42, -0.5, 0.8),
    Vector3.new(1.25, -0.1, 0.34),
    Vector3.new(-1.2, 0.7, 0.26),
    Vector3.new(0.2, 1.15, 0.3),
    Vector3.new(-0.9, -1.05, 0.22)
}
local Lit: Color3, Bright: Color3 = Color3.fromRGB(96, 103, 119), Color3.fromRGB(106, 113, 128)
local White: Color3 = Color3.fromRGB(232, 240, 252)
local HitId: number, StepId: number = 9125965109, 9125965053

local Snowballs = {}

local function NewFighters(): {Fighter}
    local Fighters: {Fighter} = {}
    for Index: number, v: BasePart in Snowmen.Take() do
        local Large: boolean = v.Size.Y > 5
        local Ground: Vector3 = Kit.GetGround(Large and -7 or 27, Large and -60 or -59)
        Fighters[Index] = {
            Part = v,
            Home = v.CFrame,
            Post = Ground + Vector3.new(0, v.Size.Y * 0.47, 0),
            Side = Large and 1 or -1,
            Height = v.Size.Y,
            Throw = -9,
            Hurt = -9
        }
    end

    table.sort(Fighters, function(a: Fighter, b: Fighter)
        return a.Height > b.Height
    end)

    return Fighters
end

local function NewThrows(Dice: Random, Fighters: {Fighter}): {Throw}
    local Throws: {Throw}, Time: number, Number: number = {}, WalkTime + 1, 0
    while Time < Big[1] do
        Number += 1
        local By: number = Number % 2 + 1
        local Other: Fighter, Hits: boolean = Fighters[3 - By], Dice:NextNumber() < 0.55
        local Miss: Vector3 =
            Vector3.new(Dice:NextNumber(3, 7) * -Other.Side, -Other.Height * 0.4, Dice:NextNumber(-5, 4))
        table.insert(Throws, {
            Time = Time,
            By = By,
            Hits = Hits,
            To = Other.Post + (Hits and Vector3.new(0, Other.Height * 0.12, 0) or Miss),
            Done = false
        })
        Time += Dice:NextNumber(1.2, 1.9)
    end

    table.insert(Throws, {Time = WindowTime, By = 2, Hits = false, To = Glass, Done = false})
    table.sort(Throws, function(a: Throw, b: Throw)
        return a.Time < b.Time
    end)

    return Throws
end

local function AddWall(Stage: Types.Stage, X: number, Z: number): {Part}
    local Wall: {Part} = {}
    for Index = 1, 4 do
        local Block: Part = Kit.Block(Stage.Folder, Vector3.new(3, 2.7, 2.2), White, Enum.Material.Snow)
        Kit.Make(Instance.new("SpecialMesh"), Block, {MeshType = Enum.MeshType.Sphere})
        Block:SetAttribute("Top", Kit.GetGround(X, Z + Index * 1.7 - 4) + Vector3.new(0, Index % 2 * 0.4 + 0.5, 0))
        Wall[Index] = Block
    end

    return Wall
end

local function AddSplat(Stage: Types.Stage): {Part}
    local Splat: {Part} = {}
    for Index: number, v: Vector3 in Clumps do
        local Color: Color3 = Lit:Lerp(Bright, Index % 3 / 2)
        Splat[Index] = Kit.Block(Stage.Folder, Vector3.new(v.Z, v.Z * 0.9, 0.18), Color, Enum.Material.Neon)
        Kit.Make(Instance.new("SpecialMesh"), Splat[Index], {MeshType = Enum.MeshType.Sphere})
    end

    return Splat
end

local function Slide(Splat: {Part}, Share: number): ()
    for Index: number, v: Part in Splat do
        local Down: number = Share * Share * (5 + Index % 3 * 1.4)
        v.CFrame = Share < 1 and CFrame.new(Glass + Vector3.new(Clumps[Index].X, Clumps[Index].Y - Down, 0)) or Kit.Away
    end
end

local function AddPuff(Stage: Types.Stage): (Part, ParticleEmitter)
    local Spot: Part = Kit.Dot(Stage.Folder)

    return Spot,
        Kit.Emitter(Spot, {
            Color = ColorSequence.new(White),
            Size = NumberSequence.new(0.55, 0.1),
            Transparency = NumberSequence.new(0, 0.8),
            Lifetime = NumberRange.new(0.5, 1.1),
            Speed = NumberRange.new(5, 12),
            SpreadAngle = Vector2.new(180, 180),
            Acceleration = Vector3.new(0, -26, 0),
            LightEmission = 0.3,
            LightInfluence = 0.4
        })
end

local function Stand(Fighter: Fighter, Elapsed: number, Length: number): ()
    local Go: number, Back: number = Kit.Ease(Elapsed / WalkTime), Kit.Ease((Elapsed - Length + 5.5) / 4.6)
    local Share: number = Go * (1 - Back)
    local Moves: boolean = Share > 0.01 and Share < 0.99
    local Beat: number = Elapsed * 7 + Fighter.Side
    local Facing: CFrame = CFrame.lookAlong(Vector3.zero, Vector3.new(Fighter.Side, 0, 0.35))
    local Turn: CFrame = Fighter.Home.Rotation:Lerp(Facing, math.min(Share * 3, 1))
    local Push: number = Kit.Swell(Elapsed, Fighter.Throw - 0.4, Fighter.Throw + 0.5, 0.35) * -0.38
    local Hurt: number = Kit.Swell(Elapsed, Fighter.Hurt, Fighter.Hurt + 0.7, 0.25) * 0.4
    local Fallen: number = Fighter.Side == 1
            and Kit.Ease((Elapsed - Big[3]) / 0.5) * (1 - Kit.Ease((Elapsed - Big[3] - 2.4) / 0.8))
        or 0
    local Lift: number = Moves and math.abs(math.sin(Beat)) * 0.9
        or math.abs(math.sin(Elapsed * 2.6 + Fighter.Side)) * 0.18
    Fighter.Part.CFrame = CFrame.new(
        Fighter.Home.Position:Lerp(Fighter.Post, Share) + Vector3.new(0, Lift - Fallen * Fighter.Height * 0.26, 0)
    ) * Turn * CFrame.Angles(Push + Hurt + Fallen * 1.35, 0, Moves and math.sin(Beat) * 0.1 or 0)
end

local function NewFight(Stage: Types.Stage): Fight
    local Fighters: {Fighter} = NewFighters()
    local Spot: Part, Puff: ParticleEmitter = AddPuff(Stage)
    local Fight: Fight = {
        Fighters = Fighters,
        Throws = NewThrows(Stage.Dice, Fighters),
        Walls = {AddWall(Stage, 2, -60), AddWall(Stage, 20, -59)},
        Balls = {},
        Giant = Kit.Block(Stage.Folder, Vector3.one, White, Enum.Material.Snow, Enum.PartType.Ball),
        Splat = AddSplat(Stage),
        Spot = Spot,
        Puff = Puff,
        Share = math.max(Stage.Share, 0.4),
        Hit = Kit.Speaker(Spot, HitId, 0.6, 110, false),
        BigHit = Kit.Speaker(Spot, StepId, 0.8, 130, false),
        Landed = false
    }
    for Index = 1, BallCount do
        Fight.Balls[Index] = Kit.Block(Stage.Folder, Vector3.one * 1.3, White, Enum.Material.Snow, Enum.PartType.Ball)
    end

    return Fight
end

local function Burst(Fight: Fight, Place: Vector3, Count: number): ()
    Fight.Spot.CFrame = CFrame.new(Place)
    Fight.Puff:Emit(math.round(Count * Fight.Share))
end

local function Fly(Fight: Fight, Throw: Throw, Ball: Part, Elapsed: number): ()
    local By: Fighter, Age: number = Fight.Fighters[Throw.By], (Elapsed - Throw.Time) / FlyTime
    By.Throw = Throw.Time
    if Age < 1 then
        local From: Vector3 = By.Post + Vector3.new(By.Side * 1.4, By.Height * 0.36, 0)
        Ball.CFrame = CFrame.new(From:Lerp(Throw.To, Age) + Vector3.new(0, math.sin(Age * math.pi) * 6.5, 0))
        return
    end

    Throw.Done = true
    Ball.CFrame = Kit.Away
    Burst(Fight, Throw.To, 18)
    Kit.Play(Fight.Hit, 0.9 + Throw.Time % 0.3)
    if Throw.Hits then
        Fight.Fighters[3 - Throw.By].Hurt = Elapsed
    end
end

local function ThrowGiant(Fight: Fight, Elapsed: number): ()
    local Small: Fighter, Large: Fighter = Fight.Fighters[2], Fight.Fighters[1]
    local Size: number = 0.6 + Kit.Ease((Elapsed - Big[1]) / (Big[2] - Big[1])) * 4.6
    local Hold: Vector3 = Small.Post + Vector3.new(0, Small.Height * 0.5 + Size * 0.45, 0)
    local Age: number = math.clamp((Elapsed - Big[2]) / (Big[3] - Big[2]), 0, 1)
    if Age < 1 then
        local Point: Vector3 = Hold:Lerp(Large.Post, Age) + Vector3.new(0, math.sin(Age * math.pi) * 9, 0)
        Fight.Giant.Size = Vector3.one * Size
        Fight.Giant.CFrame = CFrame.new(Point) * CFrame.Angles(0, 0, Age * 7)
    elseif not Fight.Landed then
        Fight.Landed = true
        Fight.Giant.CFrame = Kit.Away
        Burst(Fight, Large.Post, 60)
        Kit.Play(Fight.BigHit, 0.8)
    end
end

local function RaiseWalls(Walls: {{Part}}, Rise: number): ()
    for _, Wall: {Part} in Walls do
        for _, v: Part in Wall do
            v.CFrame = CFrame.new(v:GetAttribute("Top") :: Vector3 - Vector3.new(0, (1 - Rise) * 3.4, 0))
        end
    end
end

function Snowballs.New(Stage: Types.Stage): Types.Act
    local Fight: Fight = NewFight(Stage)

    return {
        Draw = function(Elapsed: number)
            RaiseWalls(Fight.Walls, Kit.Swell(Elapsed, 2, Stage.Length - 1, 3))
            for Index: number, v: Throw in Fight.Throws do
                if not v.Done and v.Time <= Elapsed then
                    Fly(Fight, v, Fight.Balls[Index % BallCount + 1], Elapsed)
                end
            end

            if Elapsed > Big[1] then
                ThrowGiant(Fight, Elapsed)
            end

            if Elapsed > WindowTime + FlyTime then
                Slide(Fight.Splat, math.clamp((Elapsed - WindowTime - FlyTime) / 15, 0, 1))
            end

            for _, v: Fighter in Fight.Fighters do
                Stand(v, Elapsed, Stage.Length)
            end
        end,
        Stop = function()
            for _, v: Fighter in Fight.Fighters do
                v.Part.CFrame = v.Home
            end

            Snowmen.Release()
        end
    }
end

return Snowballs