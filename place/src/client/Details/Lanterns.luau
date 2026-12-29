--!strict
local Types = require(script.Parent.Parent.Core.Types)
local View = require(script.Parent.Parent.Core.View)

local Rate: number = 20
local Reach: number = 95
local LongestArm: number = 1.7
local Fixed: {string} = {"Post", "Arm", "Brace"}

local Swings: boolean = true
local Lanterns = {}

local function StartLantern(Context: Types.Context, Model: Instance, Hook: BasePart): ()
    local Pin: Vector3 = Hook.Position + Vector3.new(0, Hook.Size.Y / 2, 0)
    local Phase: number = Hook.Position.X * 0.37 + Hook.Position.Z * 0.21
    local Parts: {BasePart}, Offsets: {CFrame}, Places: {CFrame} = {}, {}, {}
    for _, v: Instance in Model:GetChildren() do
        if v:IsA("BasePart") and not table.find(Fixed, v.Name) and (v.Position - Hook.Position).Magnitude < LongestArm then
            table.insert(Parts, v)
            table.insert(Offsets, CFrame.new(-Pin) * v.CFrame)
        end
    end

    Context.Every("Lantern", Rate, function(_: number, Time: number)
        local Wind: Vector3 = workspace.GlobalWind
        local Swing: number = 0.02 + Wind.Magnitude * 0.014
        local TurnX: number = math.sin(Time * 1.7 + Phase) * Swing * 0.6 - Wind.Z * 0.012
        local TurnZ: number = math.sin(Time * 1.3 + Phase * 2) * Swing + Wind.X * 0.012
        local Pivot: CFrame = CFrame.new(Pin) * CFrame.Angles(TurnX, 0, TurnZ)

        for Index: number, v: CFrame in Offsets do
            Places[Index] = Pivot * v
        end
        workspace:BulkMoveTo(Parts, Places, Enum.BulkMoveMode.FireCFrameChanged)
    end, function()
        return Swings and View.Near(Pin, 2, Reach)
    end)
end

function Lanterns.Start(Context: Types.Context, Objects: {Instance}): ()
    Context.OnQuality(function(Settings: Types.Settings)
        Swings = Settings.Lanterns
    end)

    for _, v: Instance in Objects do
        local Hook: Instance? = v:FindFirstChild("Hook")
        if Hook and Hook:IsA("BasePart") and Hook.Position.Magnitude < Reach + 40 then
            StartLantern(Context, v, Hook)
        end
    end
end

return Lanterns