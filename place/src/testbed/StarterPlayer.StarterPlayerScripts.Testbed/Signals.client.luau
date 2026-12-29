local ReplicatedStorage: ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signals: any = ReplicatedStorage:WaitForChild("Testbed"):WaitForChild("Objects"):WaitForChild("Signals")

local function Add(Name: string, Key: string): ()
    Signals[Name]:SetAttribute(Key, (Signals[Name]:GetAttribute(Key) or 0) + 1)
end

local function First(): ()
    Add("Three", "First")
end

local function Second(): ()
    Add("Three", "Second")
end

local function Third(): ()
    Add("Three", "Third")
end

local function Once(): ()
    Add("Once", "Runs")
end

local function Never(): ()
    Add("Disconnected", "Runs")
end

for _, v: string in {"Three", "Once", "Waiting", "Disconnected", "None"} do
    Signals:WaitForChild(v)
end

Signals.Three.Event:Connect(First)
Signals.Three.Event:Connect(Second)
Signals.Three.Event:Connect(Third)
Signals.Once.Event:Once(Once)
Signals.Disconnected.Event:Connect(Never):Disconnect()
script:SetAttribute("Ran", true)

while true do
    Signals.Waiting.Event:Wait()
    Add("Waiting", "Runs")
end