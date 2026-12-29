--!strict
local CollectionService: CollectionService = game:GetService("CollectionService")

local Cat = require(script:WaitForChild("Cat"))
local Lanterns = require(script:WaitForChild("Lanterns"))
local Pendulum = require(script:WaitForChild("Pendulum"))
local Steam = require(script:WaitForChild("Steam"))
local Types = require(script.Parent.Core.Types)

local function Find(Root: Instance, Names: {string}, Tag: string): {Instance}
    local Found: {Instance} = CollectionService:GetTagged(Tag)
    for _, v: Instance in Root:GetDescendants() do
        if table.find(Names, v.Name) and not v:HasTag(Tag) then
            table.insert(Found, v)
        end
    end

    return Found
end

local function Start(Context: Types.Context): ()
    local Furniture: Instance = Context.Folder("Furniture")

    Steam.Start(Context, Find(Furniture, {"Mug", "CocoaMug", "Kettle"}, "Steam"))
    Cat.Start(Context, Find(Furniture, {"Cat"}, "Breathes"))
    Pendulum.Start(Context, Find(Furniture, {"Pendulum"}, "Pendulum"))
    Lanterns.Start(Context, Find(Context.Folder("Outside"), {"Lantern"}, "Sways"))
end

return {Start = Start}