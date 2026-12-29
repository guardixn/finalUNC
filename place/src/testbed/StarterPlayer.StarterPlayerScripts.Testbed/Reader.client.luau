local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService: RunService = game:GetService("RunService")

local Testbed: any = ReplicatedStorage:WaitForChild("Testbed")
local Hub: any = require(Testbed:WaitForChild("Modules"):WaitForChild("Hub"))
local Probe: any = Testbed:WaitForChild("Objects"):WaitForChild("Probe")

local Frames: number = 0

RunService.Heartbeat:Connect(function()
    Frames += 1
    Hub.Seen.Frames = Frames
    Hub.Seen.Name = Probe.Name
    Hub.Seen.Text = Probe:GetAttribute("Text")
    Probe.Value = Frames

    for _, v: () -> () in Hub.Listeners do
        pcall(v)
    end
end)
script:SetAttribute("Ran", true)