--!strict
local Players: Players = game:GetService("Players")

local Types = require(script.Parent.Core.Types)

local Reach: number = 6

local Prompts: {[Seat]: ProximityPrompt} = {}

local function Refresh(): ()
    local Character: Model? = Players.LocalPlayer.Character
    local Humanoid: Humanoid? = Character and Character:FindFirstChildOfClass("Humanoid")
    local Standing: boolean = Humanoid ~= nil and Humanoid.SeatPart == nil

    for Seat: Seat, Prompt: ProximityPrompt in Prompts do
        Prompt.Enabled = Standing and Seat.Occupant == nil
    end
end

local function AddPrompt(Seat: Seat): ()
    local Prompt: ProximityPrompt = Instance.new("ProximityPrompt")
    Prompt.Name = "SitPrompt"
    Prompt.ActionText = "Sit"
    Prompt.MaxActivationDistance = Reach
    Prompt.RequiresLineOfSight = false
    Prompt.Parent = Seat
    Prompts[Seat] = Prompt

    Seat:GetPropertyChangedSignal("Occupant"):Connect(Refresh)
    Prompt.Triggered:Connect(function(Player: Player)
        local Humanoid: Humanoid? = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
        if Humanoid and Humanoid.Health > 0 then
            Seat:Sit(Humanoid)
        end
    end)
end

local function CharacterAdded(Character: Model): ()
    local Humanoid: Humanoid = Character:WaitForChild("Humanoid") :: Humanoid

    Humanoid:GetPropertyChangedSignal("SeatPart"):Connect(Refresh)
    Refresh()
end

local function Start(Context: Types.Context): ()
    for _, v: Instance in Context.Folder("Furniture"):GetDescendants() do
        if v:IsA("Seat") then
            AddPrompt(v)
        end
    end

    Players.LocalPlayer.CharacterAdded:Connect(CharacterAdded)
    if Players.LocalPlayer.Character then
        CharacterAdded(Players.LocalPlayer.Character)
    end
end

return {Start = Start}