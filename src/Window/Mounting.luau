local Env = require("@finalUNC/Shared/Env")
local Safe = require("@finalUNC/Shared/Safe")
local Theme = require("@finalUNC/Window/Theme")

local Mounting = {}

function Mounting.Find(): { Instance }
    local Homes: { Instance } = {}
    local HasHidden: boolean, Hidden: any = Safe.Call((Env.Find("gethui")))

    local function Add(Read: () -> Instance?): ()
        pcall(function(): ()
            local Home: Instance? = Read()

            if not Home then
                return
            end

            local Screen: Instance? = Home:IsA("BasePlayerGui") and Home
                or Home:FindFirstAncestorWhichIsA("BasePlayerGui")

            if Screen and not Screen:IsA("StarterGui") then
                table.insert(Homes, Home)
            end
        end)
    end

    Add(function(): Instance?
        return HasHidden and Hidden or nil
    end)
    Add(function(): Instance?
        return game:GetService("CoreGui")
    end)
    Add(function(): Instance?
        return game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
    end)

    return Homes
end

function Mounting.RemoveOld(Homes: { Instance }): ()
    for _, Home: Instance in Homes do
        pcall(function(): ()
            for _, v: Instance in Home:GetChildren() do
                if v.Name == Theme.Title and v:IsA("ScreenGui") then
                    v:Destroy()
                end
            end
        end)
    end
end

function Mounting.Attach(Gui: ScreenGui, Homes: { Instance }): boolean
    for _, Home: Instance in Homes do
        local Success: boolean, IsInside: boolean = pcall(function(): boolean
            Gui.Parent = Home

            return Gui:IsDescendantOf(game)
        end)

        if Success and IsInside then
            return true
        end
    end

    return false
end

return Mounting
