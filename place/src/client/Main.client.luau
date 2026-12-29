--!strict
local Core: Instance = script.Parent:WaitForChild("Core")
local Loop = require(Core:WaitForChild("Loop"))
local Quality = require(Core:WaitForChild("Quality"))
local Types = require(Core:WaitForChild("Types"))

local Context: Types.Context = {
    Every = Loop.Every,
    OnQuality = Quality.OnChange,
    Folder = function(Name: string)
        return workspace:WaitForChild(Name)
    end
}

local function StartModule(Source: ModuleScript): ()
    local Success: boolean, Result: unknown = pcall(function()
        local Module: Types.Module = (require :: any)(Source)

        Module.Start(Context)
    end)

    if not Success then
        warn(`{Source.Name} did not start: {tostring(Result)}`)
    end
end

if not game:IsLoaded() then
    game.Loaded:Wait()
end

Quality.Start()
for _, v: Instance in script.Parent:GetChildren() do
    if v:IsA("ModuleScript") then
        task.spawn(StartModule, v)
    end
end

Loop.Every("Quality", 0, Quality.Watch)
Loop.Start()