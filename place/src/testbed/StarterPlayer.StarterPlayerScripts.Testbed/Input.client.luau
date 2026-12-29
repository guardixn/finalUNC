local Players: Players = game:GetService("Players")
local RunService: RunService = game:GetService("RunService")
local UserInputService: UserInputService = game:GetService("UserInputService")

local Counts: {[string]: number} = {}

local function Add(Name: string): ()
    Counts[Name] = (Counts[Name] or 0) + 1
    script:SetAttribute(Name, Counts[Name])
end

local function InputBegan(): ()
    Add("Began")
end

local function InputEnded(): ()
    Add("Ended")
end

local function InputTypeChanged(): ()
    Add("Changed")
end

local function CharacterAdded(): ()
    Add("Characters")
end

local Frames: number = 0

local function Render(): ()
    Frames += 1
end

UserInputService.InputBegan:Connect(InputBegan)
UserInputService.InputEnded:Connect(InputEnded)
UserInputService.LastInputTypeChanged:Connect(InputTypeChanged)
Players.LocalPlayer.CharacterAdded:Connect(CharacterAdded)
RunService:BindToRenderStep("TestbedRender", 2001, Render)
script:SetAttribute("Ran", true)

while true do
    script:SetAttribute("Frames", Frames)
    task.wait(1)
end