--!strict
local Players: Players = game:GetService("Players")

local Types = require(script.Parent.Core.Types)

-- The server makes the prompts and seats the player. Here they only hide while nobody could use them
local Seats: {Seat} = {}

local function Refresh(): ()
    local Character: Model? = Players.LocalPlayer.Character
    local Humanoid: Humanoid? = Character and Character:FindFirstChildOfClass("Humanoid")
    local Standing: boolean = Humanoid ~= nil and Humanoid.SeatPart == nil

    for _, v: Seat in Seats do
        local Prompt: Instance? = v:FindFirstChild("SitPrompt")
        if Prompt and Prompt:IsA("ProximityPrompt") then
            Prompt.Enabled = Standing and v.Occupant == nil
        end
    end
end

local function CharacterAdded(Character: Model): ()
    local Humanoid: Humanoid = Character:WaitForChild("Humanoid") :: Humanoid

    Humanoid:GetPropertyChangedSignal("SeatPart"):Connect(Refresh)
    Refresh()
end

local function Start(Context: Types.Context): ()
    for _, v: Instance in Context.Folder("Furniture"):GetDescendants() do
        if v:IsA("Seat") then
            table.insert(Seats, v)
            v:GetPropertyChangedSignal("Occupant"):Connect(Refresh)
            v.ChildAdded:Connect(Refresh)
        end
    end

    Players.LocalPlayer.CharacterAdded:Connect(CharacterAdded)
    if Players.LocalPlayer.Character then
        CharacterAdded(Players.LocalPlayer.Character)
    end
end

return {Start = Start}
