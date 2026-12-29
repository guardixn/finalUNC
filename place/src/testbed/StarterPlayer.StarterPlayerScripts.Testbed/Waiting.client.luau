TestbedNumber = 4217
TestbedText = "snow"

function TestbedAdd(First: number, Second: number): number
    return First + Second
end

script:SetAttribute("Ran", true)

while true do
    task.wait(1)
end