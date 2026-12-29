local Types = require("@finalUNC/Types")

local FrameRate = {}

local WindowFrames: number = 6
local MostScriptTime: number = 0.4

local function WatchFrames(Test: Types.Test): { any }
    local RunService = game:GetService("RunService")
    local Frames: { any }, Began: number = {}, 0

    local function Begin(): ()
        Began = os.clock()
    end

    local function End(): ()
        if #Frames > 0 then
            Frames[#Frames].Scripts += os.clock() - Began
        end
    end

    for Name: string, Action: () -> () in
        {
            RenderStepped = function(): ()
                Begin()
                table.insert(Frames, {
                    Start = Began,
                    Scripts = 0,
                })
            end,
            PreRender = function(): ()
                task.defer(End)
            end,
            PreAnimation = Begin,
            Heartbeat = function(): ()
                task.defer(End)
            end,
        }
    do
        Test:Connect(RunService[Name], Action)
    end

    return Frames
end

local function Summarize(Frames: { any }): (number, number)
    if #Frames <= WindowFrames then
        return 0, 0
    end

    local Total: number, Longest: number, Scripts: number = 0, 0, 0

    for Index: number = #Frames - WindowFrames, #Frames - 1 do
        local Seconds: number = Frames[Index + 1].Start - Frames[Index].Start

        Total += Seconds
        Longest = math.max(Longest, Seconds)
        Scripts += Frames[Index].Scripts
    end

    return (WindowFrames - 1) / (Total - Longest), Scripts / Total
end

function FrameRate.Reach(Test: Types.Test, Low: number, High: number, Seconds: number): (number, number)
    local Frames: { any }, Rate: number, ScriptTime: number = WatchFrames(Test), 0, 0

    Test:Until(function()
        Rate, ScriptTime = Summarize(Frames)

        return Rate >= Low and Rate <= High
    end, Seconds)

    return Rate, ScriptTime
end

function FrameRate.NeedIdleFrames(Test: Types.Test, ScriptTime: number): ()
    if ScriptTime > MostScriptTime then
        Test:Skip(
            "scripts use most of the time of each frame here. A loop in a script can also slow the game down, so this does not prove a cap"
        )
    end
end

local function IsCap(Value: any): boolean
    return type(Value) == "number" and (Value == 0 or Value >= 20 and Value < math.huge)
end

function FrameRate.KeepCap(Test: Types.Test, SetCap: any): ()
    local Success: boolean, Old: any = pcall(Test:Find("getfpscap"))

    if not Success or not IsCap(Old) then
        Success, Old = pcall(function()
            return UserSettings():GetService("UserGameSettings").FramerateCap
        end)

        if not Success or not IsCap(Old) or Old == 0 then
            Test:Note("the old frame rate cap could not be read, so the check removed the cap at the end")
            Old = 0
        end
    end

    Test:Defer(function()
        SetCap(Old)
    end)
end

return FrameRate
