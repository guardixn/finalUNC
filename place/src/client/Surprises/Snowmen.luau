--!strict
local Types = require(script.Parent.Parent.Core.Types)
local View = require(script.Parent.Parent.Core.View)

local Rate: number = 4
local Flat: Vector3 = Vector3.new(1, 0, 1)
local LeastTurn: number = 0.9995

local Snowmen = {}

function Snowmen.Start(Context: Types.Context, Yard: Instance): ()
    local List: {BasePart} = {}
    for _, v: Instance in Yard:GetChildren() do
        if v.Name == "Snowman" and v:IsA("BasePart") then
            table.insert(List, v)
        end
    end

    Context.Every("Snowmen", Rate, function()
        for _, v: BasePart in List do
            local Camera: Camera? = workspace.CurrentCamera
            if not Camera or View.Sees(v.Position, 4) then
                continue
            end

            local Way: Vector3 = ((Camera.CFrame.Position - v.Position) * Flat).Unit
            if Way:Dot(v.CFrame.LookVector) < LeastTurn then
                v.CFrame = CFrame.lookAlong(v.Position, Way)
            end
        end
    end)
end

return Snowmen