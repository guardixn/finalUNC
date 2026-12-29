local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pulse: any = ReplicatedStorage:WaitForChild("Testbed"):WaitForChild("Remotes"):WaitForChild("Pulse")

Pulse.OnClientEvent:Connect(function(_: string, Count: number)
    script:SetAttribute("Received", Count)
end)
script:SetAttribute("Ran", true)

local Sent: number = 0

while true do
    Sent += 1
    Pulse:FireServer("finalUNC-echo", Sent)
    script:SetAttribute("Sent", Sent)
    task.wait(1)
end