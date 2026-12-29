--!strict
local Types = require(script.Parent.Parent.Core.Types)
local View = require(script.Parent.Parent.Core.View)

type Car = {
    Angle: number,
    First: number,
    Offsets: {CFrame}
}

local LapTime: number = 15
local CarGap: number = 2.3
local WheelRadius: number = 0.27
local WhistleGap: number = 48
local HiddenRate: number = 5
local Reach: number = 60
local FullTurn: number = math.pi * 2

local Center: CFrame, Radius: number = CFrame.identity, 0
local Extra: number = 0

local Train = {LapTime = LapTime}

function Train.Hurry(Turns: number): ()
    Extra = Turns * FullTurn
end

function Train.GetRail(Time: number, Cars: number): CFrame
    local Turn: number = Time / LapTime * FullTurn + Extra - Cars * CarGap / Radius

    return Center * CFrame.Angles(0, Turn, 0) * CFrame.new(Radius, 0, 0)
end

local function GetNumber(Object: Instance, Name: string): number
    return Object:GetAttribute(Name) :: number
end

local function LoadCars(Folder: Instance, Radius: number, Parts: {BasePart}): {Car}
    local Cars: {Car} = {}
    for _, v: Instance in Folder:GetChildren() do
        local Body: BasePart = v:WaitForChild("Body") :: BasePart
        local Number: number = tonumber(string.sub(v.Name, 1, 1)) or 1
        local Car: Car = {
            Angle = -(Number - 1) * CarGap / Radius,
            First = #Parts,
            Offsets = {Body:GetAttribute("Offset") :: CFrame}
        }

        table.insert(Parts, Body)
        for _, Axle: Instance in v:GetChildren() do
            if Axle.Name == "Axle" and Axle:IsA("BasePart") then
                table.insert(Parts, Axle)
                table.insert(Car.Offsets, Axle:GetAttribute("Offset") :: CFrame)
            end
        end

        table.insert(Cars, Car)
    end

    return Cars
end

local function StartWhistle(Context: Types.Context, Whistle: Sound): ()
    local Last: number?

    Context.Every("Whistle", HiddenRate, function(_: number, Time: number)
        local Blow: number = Time // WhistleGap
        if Last and Last ~= Blow then
            Whistle:Play()
        end

        Last = Blow
    end)
end

function Train.Start(Context: Types.Context, Folder: Instance): ()
    Radius = GetNumber(Folder, "Radius")
    local Middle: Vector3 = Folder:GetAttribute("Center") :: Vector3
    Center = CFrame.new(Middle)
    local Parts: {BasePart}, Places: {CFrame} = {}, {}
    local Cars: {Car} = LoadCars(Folder, Radius, Parts)
    local Engine: Instance = Folder:WaitForChild("1Engine"):WaitForChild("Body")

    local function Move(Time: number): ()
        local Turn: number = Time / LapTime * FullTurn + Extra
        local Roll: CFrame = CFrame.Angles(-(Turn * Radius / WheelRadius) % FullTurn, 0, 0)
        for _, v: Car in Cars do
            local Rail: CFrame = Center * CFrame.Angles(0, Turn + v.Angle, 0) * CFrame.new(Radius, 0, 0)
            local Rock: number = math.sin(Time * 9 + v.Angle * 7) * 0.012

            Places[v.First + 1] = Rail * CFrame.Angles(0, 0, Rock) * v.Offsets[1]
            for Index = 2, #v.Offsets do
                Places[v.First + Index] = Rail * v.Offsets[Index] * Roll
            end
        end

        workspace:BulkMoveTo(Parts, Places, Enum.BulkMoveMode.FireCFrameChanged)
    end

    local function IsSeen(): boolean
        return View.Near(Middle, Radius + 2, Reach)
    end

    Context.Every("Train", 0, function(_: number, Time: number)
        Move(Time)
    end, IsSeen)
    Context.Every("Train unseen", HiddenRate, function(_: number, Time: number)
        Move(Time)
    end, function()
        return not IsSeen()
    end)

    StartWhistle(Context, Engine:WaitForChild("Whistle") :: Sound)
    local Rolling: Sound = Engine:WaitForChild("Rolling") :: Sound
    Rolling:Play()
end

return Train