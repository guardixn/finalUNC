--!strict
local Types = require(script.Parent.Parent.Core.Types)
local View = require(script.Parent.Parent.Core.View)

local Rate: number = 30
local Reach: number = 60
local SwingTime: number = 2
local Swing: number = 0.16

local DanceSwing: number = 0.34

local Power: number, Beat: number = 0, 0
local Pendulum = {}

function Pendulum.Dance(Share: number, Count: number): ()
    Power, Beat = Share, Count
end

function Pendulum.Start(Context: Types.Context, Objects: {Instance}): ()
    for _, v: Instance in Objects do
        if not v:IsA("PVInstance") then
            continue
        end

        local Home: CFrame = v:GetPivot()
        Context.Every("Pendulum", Rate, function(_: number, Time: number)
            local Calm: number = math.sin(Time * math.pi * 2 / SwingTime) * Swing
            local Wild: number = math.sin(Beat * math.pi) * DanceSwing
            v:PivotTo(Home * CFrame.Angles(0, 0, Calm + (Wild - Calm) * Power))
        end, function()
            return View.Near(Home.Position, 3, Reach)
        end)
    end
end

return Pendulum