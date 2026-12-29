--!strict
local Parts = require(script:WaitForChild("Parts"))

export type Look = Parts.Look
export type Animate = Parts.Animate

local Sets: {[string]: Look} = {
    Facts = require(script:WaitForChild("Facts")),
    Guests = require(script:WaitForChild("Guests")),
    Kitchen = require(script:WaitForChild("Kitchen")),
    Letters = require(script:WaitForChild("Letters")),
    Lost = require(script:WaitForChild("Lost")),
    Mystery = require(script:WaitForChild("Mystery")),
    Sports = require(script:WaitForChild("Sports")),
    Tech = require(script:WaitForChild("Tech"))
}

return Sets