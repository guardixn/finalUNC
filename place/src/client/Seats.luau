local Players: Players = game:GetService("Players")

type Context = {
    Folder: (Name: string) -> Instance
}

local Reach: number = 6

local function Start(Context: Context): ()
    local Prompts: {[Seat]: ProximityPrompt} = {}

    local function Refresh(): ()
        local Character: Model? = Players.LocalPlayer.Character
        local Humanoid: Humanoid? = Character and Character:FindFirstChildOfClass("Humanoid")
        local Standing: boolean = Humanoid ~= nil and Humanoid.SeatPart == nil

        for Seat: Seat, Prompt: ProximityPrompt in Prompts do
            Prompt.Enabled = Standing and Seat.Occupant == nil
        end
    end

    for _, v: Instance in Context.Folder("Furniture"):GetDescendants() do
        if not v:IsA("Seat") then
            continue
        end

        local Prompt: ProximityPrompt = Instance.new("ProximityPrompt")
        Prompt.Name = "SitPrompt"
        Prompt.ActionText = "Sit"
        Prompt.MaxActivationDistance = Reach
        Prompt.RequiresLineOfSight = false
        Prompt.Parent = v
        Prompts[v] = Prompt

        v:GetPropertyChangedSignal("Occupant"):Connect(Refresh)
        Prompt.Triggered:Connect(function(Player: Player)
            local Humanoid: Humanoid? = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
            if Humanoid and Humanoid.Health > 0 then
                v:Sit(Humanoid)
            end
        end)
    end

    Players.LocalPlayer.CharacterAdded:Connect(function(Character: Model)
        Character:WaitForChild("Humanoid"):GetPropertyChangedSignal("SeatPart"):Connect(Refresh)
        Refresh()
    end)
    if Players.LocalPlayer.Character then
        Players.LocalPlayer.Character:WaitForChild("Humanoid"):GetPropertyChangedSignal("SeatPart"):Connect(Refresh)
    end
    Refresh()
end

return {Start = Start}