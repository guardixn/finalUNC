--!strict
local Kit = require(script.Parent.Kit)
local Rails = require(script.Parent.Parent.Christmas:WaitForChild("Train"))
local Types = require(script.Parent.Types)

type Wagon = {
    Parts: {BasePart},
    Offsets: {CFrame},
    Car: number,
    Drop: number,
    Leave: number
}

local Riders: {{any}} = {
    {"Owl", 1.3, 0.3},
    {"Duck", 1.05, 0.7},
    {"Squirrel", 1.25, 0},
    {"Cat", 1.35, 0},
    {"Goose", 1.4, 0},
    {"Yeti", 1.5, 0}
}
local Paints: {Color3} = {
    Color3.fromRGB(176, 48, 46),
    Color3.fromRGB(44, 104, 78),
    Color3.fromRGB(206, 152, 62),
    Color3.fromRGB(52, 84, 140)
}
local FirstCar: number = 5
local Turns: number = 5
local TimeWrap: number = 7200
local DropGap: number = 0.75
local WhistleId: number, RattleId: number = 9120222125, 9120223374

local Train = {}

local function NewWagon(Stage: Types.Stage, Index: number, Rider: {any}): Wagon
    local Folder: Folder = Stage.Folder
    local Wagon: Wagon = {
        Parts = {},
        Offsets = {},
        Car = FirstCar + Index - 1,
        Drop = 2 + Index * DropGap,
        Leave = Stage.Length - 6.4 + Index * 0.5
    }

    local function Add(Part: BasePart, Offset: CFrame): ()
        table.insert(Wagon.Parts, Part)
        table.insert(Wagon.Offsets, Offset)
    end

    local Paint: Color3 = Paints[Index % #Paints + 1]
    Add(
        Kit.Block(Folder, Vector3.new(0.86, 0.14, 2.1), Color3.fromRGB(60, 40, 30), Enum.Material.Wood),
        CFrame.new(0, 0.42, 0)
    )
    for _, Side: number in {-1, 1} do
        Add(Kit.Block(Folder, Vector3.new(0.08, 0.4, 2.1), Paint), CFrame.new(Side * 0.42, 0.66, 0))
        Add(Kit.Block(Folder, Vector3.new(0.86, 0.4, 0.08), Paint), CFrame.new(0, 0.66, Side * 1.02))
        Add(
            Kit.Block(
                Folder,
                Vector3.new(0.92, 0.52, 0.52),
                Color3.fromRGB(196, 146, 74),
                Enum.Material.Wood,
                Enum.PartType.Cylinder
            ),
            CFrame.new(0, 0.27, Side * 0.66)
        )
    end

    local Body: MeshPart = Kit.Mesh(Folder, Rider[1], Rider[2])
    Add(Body, CFrame.new(0, 0.5 + Rider[2] / 2, 0) * CFrame.Angles(0, Rider[3], 0))

    return Wagon
end

local function GetLift(Wagon: Wagon, Elapsed: number): number
    if Elapsed > Wagon.Leave then
        return Kit.Ease((Elapsed - Wagon.Leave) / 0.9) * 22
    end

    local Age: number = (Elapsed - Wagon.Drop) / 0.8
    if Age < 1 then
        return math.max(1 - Age * Age, 0) * 16
    end

    return math.abs(math.sin((Age - 1) * 5)) * math.max(1.6 - Age, 0) * 0.9
end

local function AddSteam(Stage: Types.Stage): (Part, ParticleEmitter)
    local Stack: Part = Kit.Dot(Stage.Folder)

    return Stack,
        Kit.Emitter(Stack, {
            Texture = Kit.Smoke,
            Color = ColorSequence.new(Color3.fromRGB(240, 236, 230)),
            Size = NumberSequence.new(0.3, 1.5),
            Transparency = NumberSequence.new(0.35, 1),
            Lifetime = NumberRange.new(0.7, 1.3),
            Speed = NumberRange.new(1.6, 2.6),
            SpreadAngle = Vector2.new(12, 12),
            LightEmission = 0.1,
            LightInfluence = 0.8,
            Rate = 16 * Stage.Share
        })
end

function Train.New(Stage: Types.Stage): Types.Act
    local Wagons: {Wagon} = {}
    for Index: number, v: {any} in Riders do
        Wagons[Index] = NewWagon(Stage, Index, v)
        Kit.Rest()
    end

    local Stack: Part, Steam: ParticleEmitter = AddSteam(Stage)
    local Whistle: Kit.Speaker = Kit.Speaker(Stack, WhistleId, 0.5, 60, false)
    local Call: Kit.Speaker, Blown: number = Kit.Speaker(Stack, RattleId, 0.4, 60, false), 0
    local Parts: {BasePart}, Places: {CFrame} = {}, {}
    for _, v: Wagon in Wagons do
        table.move(v.Parts, 1, #v.Parts, #Parts + 1, Parts)
    end

    return {
        Draw = function(Elapsed: number)
            local Time: number, First: number = workspace:GetServerTimeNow() % TimeWrap, 0
            Rails.Hurry(Turns * Kit.Ease((Elapsed - 5) / (Stage.Length - 12)))
            for _, v: Wagon in Wagons do
                local Lift: number = GetLift(v, Elapsed)
                local Rail: CFrame = Lift < 15.9 and Rails.GetRail(Time, v.Car) * CFrame.new(0, Lift, 0) or Kit.Away
                for Index: number, Offset: CFrame in v.Offsets do
                    Places[First + Index] = Rail * Offset
                end

                First += #v.Parts
            end

            workspace:BulkMoveTo(Parts, Places, Enum.BulkMoveMode.FireCFrameChanged)
            Stack.CFrame = Rails.GetRail(Time, 0) * CFrame.new(0, 1.75, -0.7)
            Steam.Enabled = Elapsed > 4 and Elapsed < Stage.Length - 5

            local Blow: number = Elapsed > 1 and 1 or 0
            if Elapsed > Stage.Length * 0.5 then
                Blow = 2
            end

            if Blow > Blown then
                Kit.Play(Blow == 1 and Whistle or Call)
                Blown = Blow
            end
        end,
        Stop = function()
            Rails.Hurry(0)
        end
    }
end

return Train