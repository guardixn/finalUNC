local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService: RunService = game:GetService("RunService")
local SharedTableRegistry: SharedTableRegistry = game:GetService("SharedTableRegistry")

local Session: any = ReplicatedStorage:WaitForChild("Testbed"):WaitForChild("Remotes"):WaitForChild("Session")
local Values: any = Session:InvokeServer("Claim", "Worker")

shared.TestbedSecret = Values and Values.Actor

local Table: SharedTable = SharedTableRegistry:GetSharedTable("Testbed")

while Table.Number ~= 4217 do
    task.wait()
    Table = SharedTableRegistry:GetSharedTable("Testbed")
end

RunService.Heartbeat:ConnectParallel(function()
    SharedTable.increment(Table, "Count", 1)
end)

script:SetAttribute("Ran", true)

local Beats: number = 0

while true do
    task.desynchronize()
    Beats += 1
    task.synchronize()
    script:SetAttribute("Beats", Beats)
    task.wait(1)
end