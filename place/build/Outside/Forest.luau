--!strict
type Spot = {
    X: number,
    Z: number,
    Score: number
}

local NearCell: number = 10
local NearLimit: number = 340
local NearCount: number = 800
local FarCell: number = 19
local FarLimit: number = 640
local FarCount: number = 380
local ShadowReach: number = 130
local Kinds: {{any}} = {
    {"PineB", 26, 46, 1},
    {"PineC", 22, 42, 0.8},
    {"PineD", 20, 40, 1},
    {"PineE", 22, 42, 2.5},
    {"PineF", 24, 46, 0.6},
    {"PineF", 28, 50, 0.6}
}

local Young: {Vector3} = {
    Vector3.new(-37, 11, -84),
    Vector3.new(-43, 14, -92),
    Vector3.new(-31, 8, -92),
    Vector3.new(-52, 12, -74),
    Vector3.new(52, 10, -104),
    Vector3.new(60, 14, -110),
    Vector3.new(71, 11, -70),
    Vector3.new(58, 8, -60),
    Vector3.new(48, 12, -284),
    Vector3.new(97, 15, -288)
}

local function CastsShadow(X: number, Z: number): boolean
    return X * X + Z * Z < ShadowReach * ShadowReach
end

local function GetSpots(
    Random: Random,
    Cell: number,
    Limit: number,
    GetScore: (number, number, number) -> number?
): {Spot}
    local Spots: {Spot} = {}
    for GridX = -Limit, Limit, Cell do
        for GridZ = -Limit, Limit, Cell do
            local X: number = GridX + Random:NextNumber(-0.4, 0.4) * Cell
            local Z: number = GridZ + Random:NextNumber(-0.4, 0.4) * Cell
            local Luck: number = Random:NextNumber()
            local Score: number? = GetScore(X, Z, math.sqrt(X * X + Z * Z))
            if Score then
                table.insert(Spots, {X = X, Z = Z, Score = Score + Luck * 0.35})
            end
        end
    end

    table.sort(Spots, function(a: Spot, b: Spot)
        return a.Score > b.Score
    end)

    return Spots
end

local function Lean(Random: Random, Degrees: number): CFrame
    local Tilt: number = math.rad(Random:NextNumber(0, Degrees))
    local Turn: number = Random:NextNumber(0, math.pi * 2)

    local Spin: number = Random:NextNumber(0, math.pi * 2)

    return CFrame.Angles(0, Turn, 0) * CFrame.Angles(Tilt, 0, 0) * CFrame.Angles(0, Spin, 0)
end

return function(Outside: any): string
    local Generator: Random = Random.new(Outside.Seed)
    local Folder: Folder = Outside.Reset("Forest")
    local Near: Folder, Far: Folder = Instance.new("Folder"), Instance.new("Folder")
    Near.Name = "Near"
    Near.Parent = Folder
    Far.Name = "Far"
    Far.Parent = Folder

    local NearSpots: {Spot} = GetSpots(Generator, NearCell, NearLimit, function(X: number, Z: number, Radius: number)
        if Radius > NearLimit or math.abs(X) < 66 and Z > -58 and Z < 66 then
            return nil
        end
        if X > -46 and X < 66 and Z < -40 and Z > -290 or math.abs(X) < 80 and Z < -30 and Z > -78 then
            return nil
        end
        if Outside.GetShore(X, Z) < 9 or Outside.GetPathDistance(X, Z) < 9 or Outside.GetHouseDistance(X, Z) < 30 then
            return nil
        end

        local Group: number = math.noise(X / 62, Z / 62, 12.5) * 1.5 + math.noise(X / 24, Z / 24, 3.5) * 0.5
        local Front: number = math.clamp(-Z / 260, -0.6, 0.7) * 0.3

        return Group + Front - Radius / 420
    end)

    for Index = 1, math.min(NearCount, #NearSpots) do
        local v: Spot = NearSpots[Index]
        local Close: boolean = v.X * v.X + v.Z * v.Z < 19600 and (v.Z < 10 or math.abs(v.X) < 60)
        local Kind: {any} = Kinds[Generator:NextInteger(Close and 1 or 4, Close and 3 or 6)]
        local Height: number = Generator:NextNumber(Kind[2], Kind[3])
        local Position: Vector3 = Outside.GetGround(v.X, v.Z)
        local Base: CFrame = CFrame.new(Position - Vector3.new(0, Kind[4], 0)) * Lean(Generator, 4)
        local Tree: MeshPart = Outside.Place(Near, Kind[1], Height, Generator:NextNumber(0.85, 1.15), Base)
        Tree.CastShadow = Close and v.Z < 0 and CastsShadow(v.X, v.Z)
        if Index % 200 == 0 then
            task.wait()
        end
    end

    for Index, v: Vector3 in Young do
        local Position: Vector3 = Outside.GetGround(v.X, v.Z)
        local Base: CFrame = CFrame.new(Position - Vector3.new(0, 0.6, 0)) * Lean(Generator, 3)
        Outside.Place(Near, Kinds[Index % 3 + 1][1], v.Y, Generator:NextNumber(1, 1.2), Base).CastShadow =
            CastsShadow(v.X, v.Z)
    end
    task.wait()

    local FarSpots: {Spot} = GetSpots(Generator, FarCell, FarLimit, function(X: number, Z: number, Radius: number)
        if Radius < 270 or Radius > FarLimit or Outside.GetShore(X, Z) < 60 or Outside.GetHouseDistance(X, Z) < 40 then
            return nil
        end

        local Position: Vector3, Normal: Vector3 = Outside.GetGround(X, Z)
        if Normal.Y < 0.74 or Position.Y > 135 then
            return nil
        end

        local Group: number = math.noise(X / 85, Z / 85, 21.5) * 1.3
        local Front: number = math.clamp(-Z / 300, -0.5, 1) * 0.7

        return Group + Front - Position.Y / 190 - math.abs(Radius - 380) / 300
    end)

    for Index = 1, math.min(FarCount, #FarSpots) do
        local v: Spot = FarSpots[Index]
        local Position: Vector3 = Outside.GetGround(v.X, v.Z)
        local Spin: number = Generator:NextNumber(0, math.pi * 2)
        local Base: CFrame = CFrame.new(Position - Vector3.new(0, 4, 0)) * CFrame.Angles(0, Spin, 0)
        Outside.Place(Far, "Grove", Generator:NextNumber(28, 44), Generator:NextNumber(0.9, 1.2), Base)
        if Index % 200 == 0 then
            task.wait()
        end
    end

    Outside.Finish(Folder)

    return `near {#Near:GetChildren()} of {#NearSpots}, far {#Far:GetChildren()}`
end