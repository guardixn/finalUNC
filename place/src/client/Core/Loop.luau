--!strict
local RunService: RunService = game:GetService("RunService")

local Types = require(script.Parent.Types)
local View = require(script.Parent.View)

type Task = {
    Name: string,
    Step: number,
    Wait: number,
    Passed: number,
    Function: Types.Update,
    IsSeen: Types.Seen?
}

local TimeWrap: number = 7200
local Spread: number = 0.618

local Tasks: {Task} = {}
local Loop = {}

function Loop.Every(Name: string, Rate: number, Function: Types.Update, IsSeen: Types.Seen?): ()
    local Step: number = Rate > 0 and 1 / Rate or 0

    table.insert(Tasks, {
        Name = Name,
        Step = Step,
        Wait = Step * (#Tasks * Spread % 1),
        Passed = 0,
        Function = Function,
        IsSeen = IsSeen
    })
end

local function Run(Index: number, Task: Task, DeltaTime: number, Time: number): ()
    Task.Wait -= DeltaTime
    Task.Passed += DeltaTime
    if Task.Wait > 0 then
        return
    end

    Task.Wait = math.max(Task.Wait + Task.Step, 0)

    local IsSeen: Types.Seen? = Task.IsSeen
    if IsSeen and not IsSeen() then
        Task.Passed = 0
        return
    end

    debug.profilebegin(Task.Name)
    local Success: boolean, Result: unknown = pcall(Task.Function, Task.Passed, Time)
    debug.profileend()

    Task.Passed = 0
    if not Success then
        table.remove(Tasks, Index)
        warn(`{Task.Name} stopped: {tostring(Result)}`)
    end
end

function Loop.Start(): ()
    RunService.PreRender:Connect(function(DeltaTime: number)
        local Time: number = workspace:GetServerTimeNow() % TimeWrap

        View.Update()
        for Index = #Tasks, 1, -1 do
            Run(Index, Tasks[Index], DeltaTime, Time)
        end
    end)
end

return Loop