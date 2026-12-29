--!strict
local Types = require(script.Parent.Parent.Core.Types)
local View = require(script.Parent.Parent.Core.View)

local Rate: number = 30
local Reach: number = 60
local SwingTime: number = 2
local Swing: number = 0.16

local Pendulum = {}

function Pendulum.Start(Context: Types.Context, Objects: {Instance}): ()
    for _, v: Instance in Objects do
        if not v:IsA("PVInstance") then
            continue
        end

        local Home: CFrame = v:GetPivot()
        Context.Every("Pendulum", Rate, function(_: number, Time: number)
            v:PivotTo(Home * CFrame.Angles(0, 0, math.sin(Time * math.pi * 2 / SwingTime) * Swing))
        end, function()
            return View.Near(Home.Position, 3, Reach)
        end)
    end
end

return Pendulum