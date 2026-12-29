--!strict
local Types = require(script.Parent.Parent.Core.Types)
local View = require(script.Parent.Parent.Core.View)

local Rate: number = 15
local Reach: number = 24
local BreathTime: number = 3.4

local Cat = {}

local function Breathe(Context: Types.Context, Body: BasePart): ()
    local Size: Vector3, Home: CFrame = Body.Size, Body.CFrame

    Context.Every("Cat", Rate, function(_: number, Time: number)
        local Breath: number = math.sin(Time * math.pi * 2 / BreathTime)
        local Rise: number = Size.Y * 0.03 * Breath

        Body.Size = Size + Vector3.new(Size.X * 0.012 * Breath, Rise, 0)
        Body.CFrame = Home * CFrame.new(0, Rise / 2, 0)
    end, function()
        return View.Near(Home.Position, 2, Reach)
    end)
end

function Cat.Start(Context: Types.Context, Objects: {Instance}): ()
    for _, v: Instance in Objects do
        local Body: BasePart? = v:IsA("BasePart") and v or v:FindFirstChildWhichIsA("BasePart", true)
        if Body then
            Breathe(Context, Body)
        end
    end
end

return Cat