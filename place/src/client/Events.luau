--!strict
local ContentProvider: ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local EventTypes = require(script:WaitForChild("Types"))
local Schedule = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Schedule"))
local Types = require(script.Parent.Core.Types)

type Running = {
    Event: Schedule.Event,
    Folder: Folder,
    Act: EventTypes.Act?,
    Elapsed: number
}

local Rate: number = 5
local LeastRest: number = 6

local Current: Running?
local Share: number = 1

local function Stop(Running: Running): ()
    Current = nil
    if Running.Act and Running.Act.Stop then
        Running.Act.Stop()
    end

    for _, v: Instance in Running.Folder:GetChildren() do
        v:Destroy()
        task.wait()
    end

    Running.Folder:Destroy()
end

local function Build(Running: Running): ()
    local Source: EventTypes.Event = (require :: any)(script:WaitForChild(Running.Event.Name))
    local Act: EventTypes.Act = Source.New({
        Folder = Running.Folder,
        Dice = Random.new(Running.Event.Seed),
        Length = Running.Event.Length,
        Share = Share
    })
    if Current ~= Running then
        if Act.Stop then
            Act.Stop()
        end

        return
    end

    Running.Act = Act
    ContentProvider:PreloadAsync({Running.Folder})
end

local function Start(Event: Schedule.Event): ()
    local Folder: Folder = Instance.new("Folder")
    Folder.Name = Event.Name
    Folder.Parent = workspace

    local Running: Running = {Event = Event, Folder = Folder, Act = nil, Elapsed = 0}
    Current = Running

    local Success: boolean, Result: unknown = pcall(Build, Running)
    if not Success then
        warn(`The event {Event.Name} did not start: {tostring(Result)}`)
    end
end

local function Watch(): ()
    local Event: Schedule.Event? = Schedule.Event()
    local Running: Running? = Current
    if Running and (Event ~= Running.Event or Schedule.Now() > Running.Event.Start + Running.Event.Length) then
        Stop(Running)
        return
    end

    if Event and not Running and Schedule.Now() < Event.Start + Event.Length - LeastRest then
        Start(Event)
    end
end

local function Draw(DeltaTime: number): ()
    local Running: Running? = Current
    if not Running or not Running.Act then
        return
    end

    Running.Elapsed = Schedule.Now() - Running.Event.Start
    if Running.Elapsed <= 0 or Running.Elapsed >= Running.Event.Length then
        return
    end

    local Success: boolean, Result: unknown = pcall(Running.Act.Draw, Running.Elapsed, DeltaTime)
    if not Success then
        warn(`The event {Running.Event.Name} stopped: {tostring(Result)}`)
        Stop(Running)
    end
end

return {
    Start = function(Context: Types.Context)
        Context.OnQuality(function(Settings: Types.Settings)
            Share = Settings.Particles
        end)
        Context.Every("Events", Rate, function()
            task.spawn(Watch)
        end)
        Context.Every("Event", 0, Draw, function()
            return Current ~= nil
        end)
    end
}