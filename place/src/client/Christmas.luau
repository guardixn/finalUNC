local Workspace: Workspace = game:GetService("Workspace")

type Context = {
    OnUpdate: (Function: (DeltaTime: number, Time: number) -> ()) -> (),
    OnQuality: (Function: (Quality: number) -> ()) -> (),
    Folder: (Name: string) -> Instance
}
type Bulb = {
    Part: BasePart,
    Phase: number
}
type Car = {
    Angle: number,
    First: number,
    Offsets: {CFrame}
}

local LapTime: number = 15
local CarGap: number = 2.3
local WheelRadius: number = 0.27
local WhistleGap: number = 48
local BulbGroups: number = 24
local GroupsPerFrame: number = 2
local Dim: Color3 = Color3.fromRGB(98, 52, 30)
local Bright: Color3 = Color3.fromRGB(204, 138, 94)

local Moving: {BasePart} = {}
local Frames: {CFrame} = {}

local function LoadBulbs(Folder: Instance): {Bulb}
    local Bulbs: {Bulb} = {}
    for _, v: Instance in Folder:GetDescendants() do
        if v.Name == "Bulb" then
            table.insert(Bulbs, {
                Part = v,
                Phase = v.Position:Dot(Vector3.new(0.31, 0.43, 0.27))
                    + math.noise(v.Position.X, v.Position.Y, v.Position.Z) * 3
            })
        end
    end

    return Bulbs
end

local function LoadCars(Train: Instance): {Car}
    local Cars: {Car} = {}
    for _, v: Instance in Train:GetChildren() do
        local Offsets: {CFrame} = {}
        table.insert(Cars, {
            Angle = -(tonumber(string.sub(v.Name, 1, 1)) - 1) * CarGap / Train:GetAttribute("Radius"),
            First = #Moving,
            Offsets = Offsets
        })

        table.insert(Moving, v:WaitForChild("Body"))
        table.insert(Offsets, v.Body:GetAttribute("Offset"))
        for _, Axle: Instance in v:GetChildren() do
            if Axle.Name == "Axle" then
                table.insert(Moving, Axle)
                table.insert(Offsets, Axle:GetAttribute("Offset"))
            end
        end
    end

    return Cars
end

local function Start(Context: Context): ()
    local Folder: Instance = Context.Folder("Christmas")
    local Train: Instance = Folder:WaitForChild("Train")
    local Engine: Instance = Train:WaitForChild("1Engine"):WaitForChild("Body")
    local Bulbs: {Bulb} = LoadBulbs(Folder)
    local Cars: {Car} = LoadCars(Train)
    local Center: CFrame = CFrame.new(Train:GetAttribute("Center"))
    local Radius: number = Train:GetAttribute("Radius")

    local FirstFlame: number = #Moving
    local Flames: {CFrame} = {}
    for _, v: Instance in Folder:WaitForChild("Candles"):GetChildren() do
        if v.Name == "Flame" then
            table.insert(Moving, v)
            table.insert(Flames, v.CFrame)
        end
    end

    Context.OnQuality(function(Quality: number)
        GroupsPerFrame = Quality
    end)
    Engine.Rolling:Play()

    local Group: number, Blow: number? = 0, nil
    Context.OnUpdate(function(_: number, Time: number)
        for _ = 1, GroupsPerFrame do
            Group = (Group + 1) % BulbGroups
            for Index: number = Group + 1, #Bulbs, BulbGroups do
                local Wave: number = 0.5 + 0.5 * math.sin(Time * 1.3 + Bulbs[Index].Phase)
                Bulbs[Index].Part.Color = Dim:Lerp(Bright, 0.12 + 0.88 * Wave)
            end
        end

        local Turn: number = Time / LapTime * math.pi * 2
        for _, v: Car in Cars do
            local Rail: CFrame = Center * CFrame.Angles(0, Turn + v.Angle, 0) * CFrame.new(Radius, 0, 0)
            local Rock: number = math.sin(Time * 9 + v.Angle * 7) * 0.012
            local Roll: CFrame = CFrame.Angles(-(Turn * Radius / WheelRadius) % (math.pi * 2), 0, 0)

            Frames[v.First + 1] = Rail * CFrame.Angles(0, 0, Rock) * v.Offsets[1]
            for Index: number = 2, #v.Offsets do
                Frames[v.First + Index] = Rail * v.Offsets[Index] * Roll
            end
        end

        for Index: number, v: CFrame in Flames do
            local Sway: number = math.noise(Time * 1.7, Index * 3.1) * 0.35
            local Lift: number = math.noise(Time * 4.3, Index * 7.7) * 0.05
            Frames[FirstFlame + Index] = v * CFrame.Angles(Sway * 0.6, 0, Sway) * CFrame.new(0, Lift, 0)
        end

        Workspace:BulkMoveTo(Moving, Frames, Enum.BulkMoveMode.FireCFrameChanged)

        if Blow ~= Time // WhistleGap then
            if Blow then
                Engine.Whistle:Play()
            end
            Blow = Time // WhistleGap
        end
    end)
end

return {Start = Start}