local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Module: any = ReplicatedStorage:WaitForChild("Testbed"):WaitForChild("Modules"):WaitForChild("Detached")
local Hidden: Folder = Instance.new("Folder")
Hidden.Name = "TestbedHidden"

local Child: Part = Instance.new("Part")
Child.Name = "TestbedHiddenChild"
Child.Parent = Hidden

TestbedHidden = Hidden
TestbedDetached = require(Module)
TestbedModuleScript = Module
Module.Parent = nil
script:SetAttribute("Ran", true)

while true do
    task.wait(1)
end