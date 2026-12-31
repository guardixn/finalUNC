local Env = require("@finalUNC/Shared/Env")

local Overlay = {}

local Parents: { () -> Instance? } = {
    function(): Instance?
        return (Env.Find("gethui"))()
    end,
    function(): Instance?
        return game:GetService("CoreGui")
    end,
    function(): Instance?
        local Player: Player? = game:GetService("Players").LocalPlayer

        return Player and Player:FindFirstChildOfClass("PlayerGui")
    end,
}

function Overlay.Show(Gui: ScreenGui, IsPrivate: boolean?): boolean
    for Position: number, GetParent: () -> Instance? in Parents do
        if IsPrivate and Position == #Parents then
            return false
        end

        pcall(function(): ()
            Gui.Parent = GetParent()
        end)

        if Gui.Parent then
            return true
        end
    end

    return false
end

return Overlay
