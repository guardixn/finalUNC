local Actor: Actor = script:GetActor()

Actor:BindToMessage("Ping", function(Value: number)
    Actor:SetAttribute("Pong", Value)
end)
Actor:BindToMessageParallel("PingParallel", function(Value: number)
    task.synchronize()
    Actor:SetAttribute("PongParallel", Value)
end)

script:SetAttribute("Ran", true)

while true do
    task.wait(1)
end