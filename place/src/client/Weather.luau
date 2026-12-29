--!strict
local Aurora = require(script:WaitForChild("Aurora"))
local Types = require(script.Parent.Core.Types)
local Wind = require(script:WaitForChild("Wind"))

local function Start(Context: Types.Context): ()
    local Effects: Instance = Context.Folder("Effects")

    Wind.Start(Context, Effects:WaitForChild("Snow"))
    Aurora.Start(Context, Effects:WaitForChild("Aurora"))
end

return {Start = Start}