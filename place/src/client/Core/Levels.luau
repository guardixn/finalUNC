--!strict
local Types = require(script.Parent.Types)

local Levels: {Types.Settings} = {
    {
        Particles = 0.3,
        Snow = 0.4,
        Television = 8,
        Canvas = 0.5,
        Aurora = 0,
        Lanterns = false,
        FireMoves = false,
        LampShadows = false,
        Bloom = false,
        Props = 32,
        Trees = 0.5,
        Exposure = -0.25
    },
    {
        Particles = 0.45,
        Snow = 0.55,
        Television = 12,
        Canvas = 0.5,
        Aurora = 0,
        Lanterns = false,
        FireMoves = false,
        LampShadows = false,
        Bloom = false,
        Props = 48,
        Trees = 0.7,
        Exposure = -0.25
    },
    {
        Particles = 0.65,
        Snow = 0.7,
        Television = 15,
        Canvas = 0.75,
        Aurora = 0,
        Lanterns = true,
        FireMoves = false,
        LampShadows = false,
        Bloom = true,
        Props = 75,
        Trees = 0.85,
        Exposure = -0.12
    },
    {
        Particles = 0.85,
        Snow = 0.85,
        Television = 20,
        Canvas = 1,
        Aurora = 2,
        Lanterns = true,
        FireMoves = false,
        LampShadows = true,
        Bloom = true,
        Props = math.huge,
        Trees = 1,
        Exposure = 0
    },
    {
        Particles = 1,
        Snow = 1,
        Television = 24,
        Canvas = 1,
        Aurora = 4,
        Lanterns = true,
        FireMoves = true,
        LampShadows = true,
        Bloom = true,
        Props = math.huge,
        Trees = 1,
        Exposure = 0
    }
}

return Levels