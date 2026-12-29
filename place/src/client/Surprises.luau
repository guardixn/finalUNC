--!strict
local Eyes = require(script:WaitForChild("Eyes"))
local Snowmen = require(script:WaitForChild("Snowmen"))
local Star = require(script:WaitForChild("Star"))
local Types = require(script.Parent.Core.Types)

local function Start(Context: Types.Context): ()
    local Yard: Instance = Context.Folder("Outside"):WaitForChild("Details"):WaitForChild("Yard")

    Eyes.Start(Context, Context.Folder("Cabin"):WaitForChild("Stairs"):WaitForChild("Glow") :: BasePart)
    Snowmen.Start(Context, Yard)
    Star.Start(Context, Context.Folder("Effects"))
end

return {Start = Start}