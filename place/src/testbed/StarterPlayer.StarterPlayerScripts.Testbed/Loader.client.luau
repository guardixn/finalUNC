local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local SharedTableRegistry: SharedTableRegistry = game:GetService("SharedTableRegistry")

local Testbed: any = ReplicatedStorage:WaitForChild("Testbed")
local Actors: any = Testbed:WaitForChild("Actors")

SharedTableRegistry:SetSharedTable("Testbed", SharedTable.new({
    Number = 4217,
    Text = "snow",
    Count = 0,
    List = {1, 2, 3}
}))

for _, v: string in {"Loaded", "Config", "Action", "Tables", "Nested", "TwinOne", "TwinTwo", "TwinChanged"} do
    require(Testbed:WaitForChild("Modules"):WaitForChild(v))
end

local Listener: any = Actors:WaitForChild("Messages"):WaitForChild("Listener")
Actors:WaitForChild("Parallel"):WaitForChild("Worker")
Actors:WaitForChild("Idle")
Actors.Parent = script.Parent

while not Listener:GetAttribute("Ran") do
    task.wait()
end

Listener.Parent:SendMessage("Ping", 1)
Listener.Parent:SendMessage("PingParallel", 2)
script:SetAttribute("Ran", true)