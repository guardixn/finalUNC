local Areas: {string} = {"Cabin", "Furniture", "Christmas", "Outside", "Effects", "Screens"}
local MostParts: number = 11000
local MostLights: number = 16
local LeastSeats: number = 20

local Faults: {string} = {}
local Parts: number, Lights: number, Seats: number = 0, 0, 0

for _, Name: string in Areas do
    for _, v: Instance in workspace:WaitForChild(Name):GetDescendants() do
        if v:IsA("LuaSourceContainer") then
            table.insert(Faults, `{v:GetFullName()} is a script`)
        elseif v:IsA("Light") then
            Lights += Name == "Outside" and 0 or 1
        elseif v:IsA("BasePart") then
            Parts += 1
            Seats += v:IsA("Seat") and 1 or 0
            if not v.Anchored or v.CanTouch then
                table.insert(Faults, `{v:GetFullName()} is loose or can be touched`)
            end
            if v.Transparency < 1 and v:IsA("MeshPart") and v.CanCollide then
                table.insert(Faults, `{v:GetFullName()} is a mesh with collision`)
            end
        end
    end
end

for _, v: {any} in {{Parts, MostParts, "parts"}, {Lights, MostLights, "lights inside"}} do
    if v[1] > v[2] then
        table.insert(Faults, `{v[1]} {v[3]}, the budget is {v[2]}`)
    end
end
if Seats < LeastSeats then
    table.insert(Faults, `{Seats} seats, the lobby needs {LeastSeats}`)
end

assert(#Faults == 0, `{#Faults} faults: {table.concat(Faults, ", ")}`)

return `{Parts} parts, {Seats} seats, {Lights} lights inside, no faults`