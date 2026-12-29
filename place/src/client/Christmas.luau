--!strict
local Bulbs = require(script:WaitForChild("Bulbs"))
local Candles = require(script:WaitForChild("Candles"))
local Train = require(script:WaitForChild("Train"))
local Types = require(script.Parent.Core.Types)

local function Start(Context: Types.Context): ()
    local Folder: Instance = Context.Folder("Christmas")

    Bulbs.Start(Context, Folder)
    Candles.Start(Context, Folder:WaitForChild("Candles"))
    Train.Start(Context, Folder:WaitForChild("Train"))
end

return {Start = Start}