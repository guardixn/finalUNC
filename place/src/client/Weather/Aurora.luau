--!strict
local Types = require(script.Parent.Parent.Core.Types)
local View = require(script.Parent.Parent.Core.View)

type Ray = {
    Beam: Beam,
    Foot: Attachment,
    Head: Attachment,
    FootHome: Vector3,
    HeadHome: Vector3,
    Along: Vector3,
    Place: number,
    Brightness: number
}

local Rate: number = 20
local FarthestTurn: number = 0.35
local PowerRate: number = 10

local Power: number = 0

local Aurora = {}

function Aurora.SetPower(Value: number): ()
    Power = Value
end

local function GetRays(Folder: Instance): {Ray}
    local Rays: {Ray} = {}
    for _, v: Instance in Folder:GetChildren() do
        local Foot: Attachment? = v:IsA("Beam") and v.Attachment0 or nil
        local Head: Attachment? = v:IsA("Beam") and v.Attachment1 or nil
        if v:IsA("Beam") and Foot and Head then
            table.insert(Rays, {
                Beam = v,
                Foot = Foot,
                Head = Head,
                FootHome = Foot.Position,
                HeadHome = Head.Position,
                Along = Vector3.yAxis:Cross(Foot.Position).Unit,
                Place = Foot.Position:Dot(Vector3.new(0.004, 0, 0.004)),
                Brightness = v.Brightness
            })
        end
    end

    return Rays
end

local function MoveRay(Ray: Ray, Time: number): ()
    local Place: number = Ray.Place
    local Drift: number = math.sin(Time * 0.05 + Place * 1.7) * 42 + math.sin(Time * 0.021 + Place) * 60
    local Lift: number = math.sin(Time * 0.04 + Place * 2.3) * 22
    local Lean: number = math.sin(Time * 0.09 + Place * 3.1) * 26
    local Rise: number = Lift * 1.6 + Power * 130

    Ray.Foot.Position = Ray.FootHome + Ray.Along * Drift + Vector3.new(0, Lift, 0)
    Ray.Head.Position = Ray.HeadHome + Ray.Along * (Drift + Lean) + Vector3.new(0, Rise, 0)
    Ray.Beam.Brightness = Ray.Brightness * (0.75 + math.noise(Time * 0.16, Place * 2.4) * 0.9) * (1 + Power * 1.6)
end

function Aurora.Start(Context: Types.Context, Folder: Instance): ()
    local Rays: {Ray} = GetRays(Folder)
    local Slice: number, Slices: number = 0, 0

    Context.OnQuality(function(Settings: Types.Settings)
        Slices = Settings.Aurora > 0 and math.round(Rate / Settings.Aurora) or 0
    end)
    Context.Every("Aurora", Rate, function(_: number, Time: number)
        local Parts: number = Power > 0 and Rate // PowerRate or Slices
        Slice = Slice % Parts + 1
        for Index = Slice, #Rays, Parts do
            MoveRay(Rays[Index], Time)
        end
    end, function()
        return (Slices > 0 or Power > 0) and View.Direction().Z < FarthestTurn
    end)
end

return Aurora