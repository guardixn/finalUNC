local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

type Frame = {
    Start: number,
    Scripts: number,
}

local FrameRate = {}

local WindowFrames: number = 6
local MostScriptTime: number = 0.4

local function WatchFrames(Test: Types.TestBase): { Frame }
    local RunService = game:GetService("RunService")
    local Frames: { Frame }, Began: number = {}, 0

    local function Begin(): ()
        Began = os.clock()
    end

    local function End(): ()
        if #Frames > 0 then
            Frames[#Frames].Scripts += os.clock() - Began
        end
    end

    local function EndLater(): ()
        task.defer(End)
    end

    Test:Connect(RunService.RenderStepped, function(): ()
        Begin()
        table.insert(Frames, {
            Start = Began,
            Scripts = 0,
        })
    end)
    Test:Connect(RunService.PreRender, EndLater)
    Test:Connect(RunService.PreAnimation, Begin)
    Test:Connect(RunService.Heartbeat, EndLater)

    return Frames
end

local function Summarize(Frames: { Frame }): (number, number)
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

function FrameRate.Reach(Test: Types.TestBase, Low: number, High: number, Seconds: number): (number, number)
    local Frames: { Frame }, Rate: number, ScriptTime: number = WatchFrames(Test), 0, 0

    Test:Until(function(): boolean
        Rate, ScriptTime = Summarize(Frames)

        return Rate >= Low and Rate <= High
    end, Seconds)

    return Rate, ScriptTime
end

function FrameRate.NeedIdleFrames(Test: Types.TestBase, ScriptTime: number): ()
    if ScriptTime > MostScriptTime then
        Test:Skip(
            "scripts use most of the time of each frame here. A loop in a script can also slow the game down, so this does not prove a cap"
        )
    end
end

local function ReadCap(Read: () -> unknown): number?
    local Success: boolean, Value: unknown = pcall(Read)
    local Cap: number = Success and type(Value) == "number" and Value or -1

    return (Cap == 0 or Cap >= 20 and Cap < math.huge) and Cap or nil
end

local function ReadSetting(): number?
    local Cap: number? = ReadCap(function(): unknown
        return UserSettings():GetService("UserGameSettings").FramerateCap
    end)

    return Cap ~= 0 and Cap or nil
end

function FrameRate.KeepCap(Test: Types.TestBase, SetCap: ExecutorTypes.Of<"setfpscap">): ()
    local GetCap = Test:Find("getfpscap")
    local Old: number? = GetCap and ReadCap(GetCap) or ReadSetting()

    if not Old then
        Test:Note("the old frame rate cap could not be read, so the check removed the cap at the end")
    end

    Test:Defer(function(): ()
        SetCap(Old or 0)
    end)
end

return FrameRate
