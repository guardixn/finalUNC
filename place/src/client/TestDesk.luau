--!strict
local Players: Players = game:GetService("Players")
local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Make = require(script.Parent.Core.Make)
local Results = require(script:WaitForChild("Results"))
local Schedule = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Schedule"))
local Screen = require(script:WaitForChild("Screen"))
local Types = require(script.Parent.Core.Types)
local View = require(script.Parent.Core.View)

local Rate: number = 20
local ReadTime: number = 1
local WatchDistance: number = 60

local TestDesk = {}

local function AddGui(Glass: BasePart): SurfaceGui
    return Make(Instance.new("SurfaceGui"), nil, {
        Name = "TestDesk",
        Adornee = Glass,
        Face = Enum.NormalId.Front,
        SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
        CanvasSize = Vector2.new(Screen.Width, Screen.Height),
        LightInfluence = 0,
        Brightness = 1.5,
        ClipsDescendants = true,
        MaxDistance = 90,
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    })
end

function TestDesk.Start(Context: Types.Context): ()
    local Glass: BasePart =
        Context.Folder("Furniture"):WaitForChild("Desk"):WaitForChild("Monitor"):WaitForChild("Screen") :: BasePart
    local Place: Vector3, Front: Vector3 = Glass.Position, Glass.CFrame.LookVector
    local Gui: SurfaceGui = AddGui(Glass)
    local Shown: Screen.Screen = Screen.New(Gui)
    local Frames: number, Counted: number, Frame: number = 0, 0, 60
    local Asked: number, Found: Results.Results? = 0, nil

    Screen.Tick(Shown, 0, Frame, nil)
    Screen.Draw(Shown, 0)
    Gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

    Context.Every("Frame counter", 0, function(DeltaTime: number)
        Frames += 1
        Counted += DeltaTime
        if Counted > 0.5 then
            Frame, Frames, Counted = Frames / Counted, 0, 0
        end
    end)
    Context.Every("Test desk", Rate, function(DeltaTime: number, Time: number)
        Asked += DeltaTime
        if Asked > ReadTime then
            Asked, Found = 0, Results.Read(Screen.Names)
        end

        Screen.Tick(Shown, Schedule.Now(), Frame, Found)
        Screen.Draw(Shown, Time)
    end, function()
        return View.Near(Place, 3, WatchDistance) and View.Faces(Place, Front)
    end)
end

return TestDesk