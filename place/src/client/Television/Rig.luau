--!strict
local Away: CFrame = CFrame.new(0, -300, 0)

local Rig = {Away = Away}

function Rig.Add(Model: Model): ()
    local Humanoid: Humanoid = Instance.new("Humanoid")
    Humanoid.EvaluateStateMachine = false
    Humanoid.BreakJointsOnDeath = false
    Humanoid.RequiresNeck = false
    Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    Humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
    Humanoid.Parent = Model
end

return Rig