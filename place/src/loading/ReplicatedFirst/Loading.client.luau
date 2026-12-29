--!strict
local Players: Players = game:GetService("Players")
local ReplicatedFirst: ReplicatedFirst = game:GetService("ReplicatedFirst")

local Assets = require(script:WaitForChild("Assets"))
local Screen = require(script:WaitForChild("Screen"))
local Tour = require(script:WaitForChild("Tour"))

local Limit: number = 10
local SpawnEye: Vector3 = Vector3.new(16, 9, -1)
local SpawnLook: Vector3 = -Vector3.xAxis
local SpawnReach: number = 90

local Started: number = os.clock()
local Shown: Screen.Screen = Screen.New(Players.LocalPlayer:WaitForChild("PlayerGui"))

local function Mark(Name: string): ()
    script:SetAttribute(Name, os.clock() - Started)
end

local function IsLate(): boolean
    return os.clock() - Started > Limit
end

local function LoadSpawn(): {Instance}
    local First: {Instance}, Later: {Instance} = Assets.Find(SpawnEye, SpawnLook, SpawnReach)
    local Done: number = #First > 0 and 0 or 1

    Assets.Load(First, function(Share: number)
        Done = Share
        Screen.Show(Shown, 0.2 + Share * 0.7, Share < 0.5 and "Lighting the fire" or "Hanging up the stockings")
    end)
    while Done < 1 and not IsLate() do
        task.wait()
    end

    return Later
end

local function Load(): {Instance}
    Screen.Show(Shown, 0.1, "Carrying in the firewood")
    while not game:IsLoaded() and not IsLate() do
        task.wait()
    end

    Mark("Loaded")

    local Later: {Instance} = LoadSpawn()
    Mark("SpawnView")
    Screen.Show(Shown, 1, "The cocoa is ready")
    Tour.Walk(IsLate)

    return Later
end

ReplicatedFirst:RemoveDefaultLoadingScreen()
task.delay(Limit, Screen.Close, Shown)

local Success: boolean, Result: {Instance} | string = pcall(Load)
Mark("Ready")
Screen.Close(Shown)
if type(Result) == "string" then
    warn(`The loading screen stopped early: {Result}`)
elseif Success then
    Assets.LoadSlowly(Result)
    Mark("Everything")
end