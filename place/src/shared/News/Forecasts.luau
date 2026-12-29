--!strict
local Types = require(script.Parent.Types)

local Forecasts: {Types.Forecast} = {
    {
        Title = "SNOW, THEN MORE SNOW",
        Lines = {
            "Hello from the weather desk. Tonight we expect snow. Tomorrow we expect the same snow, but deeper. Cocoa Bay stays cloudy with a smell of chocolate.",
            "North Ridge gets strong wind, so please hold on to your hat, or to somebody else's hat. My advice for the weekend is a blanket. Two blankets are a cave."
        },
        Places = {
            {Name = "Snowfall Village", Sky = "Snow", Low = -6},
            {Name = "North Ridge", Sky = "Wind", Low = -18},
            {Name = "Cocoa Bay", Sky = "Cloud", Low = -2},
            {Name = "Frozen Lake", Sky = "Snow", Low = -11},
            {Name = "Pine Crossing", Sky = "Clear", Low = -8}
        }
    },
    {
        Title = "A 100% CHANCE OF COZY",
        Lines = {
            "The weather desk is open again. A soft front of large flakes comes from the north. It is friendly, but it will not take off its shoes.",
            "In the valley you get stars and a cold nose. Near a fireplace you get twenty four degrees and light snoring. Drive slowly, and give way to geese."
        },
        Places = {
            {Name = "Snowfall Village", Sky = "Clear", Low = -9},
            {Name = "North Ridge", Sky = "Snow", Low = -21},
            {Name = "Cocoa Bay", Sky = "Snow", Low = -3},
            {Name = "Frozen Lake", Sky = "Clear", Low = -14},
            {Name = "Pine Crossing", Sky = "Snow", Low = -7}
        }
    },
    {
        Title = "NORTHERN LIGHTS TONIGHT",
        Lines = {
            "Good evening. Look up tonight, because the northern lights are on. The sky chose green. We asked for a little purple, and it will think about it.",
            "Around midnight, some clouds want to see it too, and they will stand in front of you. Frozen Lake stays frozen. This is the easiest part of my job."
        },
        Places = {
            {Name = "Snowfall Village", Sky = "Clear", Low = -10},
            {Name = "North Ridge", Sky = "Clear", Low = -19},
            {Name = "Cocoa Bay", Sky = "Cloud", Low = -4},
            {Name = "Frozen Lake", Sky = "Clear", Low = -16},
            {Name = "Pine Crossing", Sky = "Cloud", Low = -9}
        }
    },
    {
        Title = "STORM WITH GOOD MANNERS",
        Lines = {
            "A storm arrives tonight at eight. It called before, which was very polite. Please bring in your sleds, your chairs and your snowmen, if they want to.",
            "Tomorrow starts with sun for six minutes. Use them well. After that, it snows sideways for a change. I wore a scarf today, and I am already made of feathers."
        },
        Places = {
            {Name = "Snowfall Village", Sky = "Wind", Low = -8},
            {Name = "North Ridge", Sky = "Wind", Low = -23},
            {Name = "Cocoa Bay", Sky = "Snow", Low = -5},
            {Name = "Frozen Lake", Sky = "Wind", Low = -13},
            {Name = "Pine Crossing", Sky = "Snow", Low = -10}
        }
    }
}

return Forecasts