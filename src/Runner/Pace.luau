local Safe = require("@finalUNC/Shared/Safe")

local Pace = {}

local FrameBudget: number = 1 / 90
local LastYield: number = os.clock()

function Pace.Breathe(): ()
    if os.clock() - LastYield < FrameBudget then
        return
    end

    Safe.Rest()
    LastYield = os.clock()
end

function Pace.Reset(): ()
    LastYield = os.clock()
end

return Pace
