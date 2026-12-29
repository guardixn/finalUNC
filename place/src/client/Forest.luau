--!strict
local Types = require(script.Parent.Core.Types)

local FarAway: number = 170
local Spread: number = 0.618
local LeastGreen: number = 0.35
local Slice: number = 40

local Hides: {[BasePart]: boolean} = {}

local function Find(Root: Instance, Name: string?, Reach: number): {BasePart}
    local Parts: {BasePart} = {}
    for _, v: Instance in Root:GetDescendants() do
        if v:IsA("BasePart") and v.Position.Magnitude > Reach and (not Name or v.Name == Name) then
            table.insert(Parts, v)
        end
    end

    return Parts
end

local function Thin(Parts: {BasePart}, Share: number): ()
    local Changes: number = 0
    for Index: number, v: BasePart in Parts do
        local Hidden: boolean = Index * Spread % 1 >= Share
        if (Hides[v] or false) == Hidden then
            continue
        end

        Hides[v] = Hidden
        v.LocalTransparencyModifier = Hidden and 1 or 0
        Changes += 1
        if Changes % Slice == 0 then
            task.wait()
        end
    end
end

local function Start(Context: Types.Context): ()
    local Trees: {BasePart} = Find(Context.Folder("Outside"):WaitForChild("Forest"), nil, FarAway)
    local Greens: {BasePart} = Find(Context.Folder("Christmas"), "Sprig", 0)

    Context.OnQuality(function(Settings: Types.Settings)
        Thin(Trees, Settings.Trees)
        Thin(Greens, LeastGreen + (1 - LeastGreen) * Settings.Trees)
    end)
end

return {Start = Start}