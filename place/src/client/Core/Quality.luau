--!strict
local Stats: Stats = game:GetService("Stats")
local UserInputService: UserInputService = game:GetService("UserInputService")

local Governor = require(script.Parent.Governor)
local Levels = require(script.Parent.Levels)
local Types = require(script.Parent.Types)

local Window: number = 2
local WarmUp: number = 8
local LongestFrame: number = 0.25
local TouchLevel: number = 3

local Preferences: UserGameSettings = UserSettings():GetService("UserGameSettings")
local Listeners: {Types.Listener} = {}
local State: Governor.Governor = Governor.New(#Levels, #Levels)
local Applied: number = 0
local Focused: boolean = true
local Frames: number, Elapsed: number = 0, -WarmUp

local Quality = {}

local function GetCeiling(): number
    local Saved: number = Preferences.SavedQualityLevel.Value

    return Saved == 0 and #Levels or math.clamp(math.ceil(Saved / 2), 1, #Levels)
end

local function Tell(Level: number): ()
    for _, v: Types.Listener in Listeners do
        if Applied ~= Level then
            return
        end

        task.spawn(v, Levels[Level])
        task.wait()
    end
end

local function Apply(Level: number): ()
    if Applied == Level then
        return
    end

    Applied = Level
    State.Level = Level
    script:SetAttribute("Level", Level)
    task.spawn(Tell, Level)
end

local function Reset(): ()
    Frames, Elapsed = 0, 0
end

function Quality.OnChange(Function: Types.Listener): ()
    table.insert(Listeners, Function)
    Function(Levels[Applied])
end

function Quality.Watch(DeltaTime: number): ()
    if not Focused or DeltaTime > LongestFrame then
        Elapsed = math.min(Elapsed, 0)
        Frames = 0
        return
    end

    Elapsed += DeltaTime
    if Elapsed <= 0 then
        return
    end

    Frames += 1
    if Elapsed < Window then
        return
    end

    local Frame: number = Elapsed / Frames

    Apply(Governor.Judge(State, Frame, Elapsed, Stats.RenderGPUFrameTime / Frame))
    Reset()
end

function Quality.Start(): ()
    local Touch: boolean = UserInputService.PreferredInput == Enum.PreferredInput.Touch

    State.Ceiling = GetCeiling()
    Apply(math.min(State.Ceiling, Touch and TouchLevel or #Levels))

    Preferences:GetPropertyChangedSignal("SavedQualityLevel"):Connect(function()
        local Ceiling: number = GetCeiling()
        if State.Ceiling ~= Ceiling then
            State = Governor.New(Ceiling, Ceiling)
            Apply(Ceiling)
        end
    end)
    script:GetAttributeChangedSignal("Level"):Connect(function()
        local Level: number? = script:GetAttribute("Level") :: number?
        Apply(math.clamp(Level or Applied, 1, #Levels))
    end)

    UserInputService.WindowFocusReleased:Connect(function()
        Focused = false
    end)
    UserInputService.WindowFocused:Connect(function()
        Focused = true
        Reset()
    end)
end

return Quality