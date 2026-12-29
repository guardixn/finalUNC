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
    },
    {
        Title = "FOG. WE THINK",
        Lines = {
            "There is fog on the lake tonight. I know this, because I cannot see the lake. I also cannot see this map. I am pointing at things, and I hope.",
            "If you meet a shape in the fog, say good evening. It is a neighbor or a tree, and both like it. The fog leaves tomorrow, or it moves in. It brought a chair."
        },
        Places = {
            {Name = "Snowfall Village", Sky = "Fog", Low = -4},
            {Name = "North Ridge", Sky = "Cloud", Low = -15},
            {Name = "Cocoa Bay", Sky = "Fog", Low = -1},
            {Name = "Frozen Lake", Sky = "Fog", Low = -9},
            {Name = "Pine Crossing", Sky = "Fog", Low = -5}
        }
    },
    {
        Title = "MINUS 6. FEELS LIKE A HUG",
        Lines = {
            "Tonight we have minus six degrees. With a scarf it feels like minus two. With somebody next to you it feels like summer. This is science. I asked around.",
            "On North Ridge it is minus twenty two. There it only feels like minus twenty two. The snow stays soft, and the roads stay exciting."
        },
        Places = {
            {Name = "Snowfall Village", Sky = "Snow", Low = -6},
            {Name = "North Ridge", Sky = "Clear", Low = -22},
            {Name = "Cocoa Bay", Sky = "Cloud", Low = -3},
            {Name = "Frozen Lake", Sky = "Snow", Low = -12},
            {Name = "Pine Crossing", Sky = "Clear", Low = -9}
        }
    },
    {
        Title = "THE WIND HAS A NEW HOBBY",
        Lines = {
            "The wind has a new hobby. It collects hats. So far it has forty of them, and it is looking for something in green. Please hold on to yours until midnight.",
            "After midnight it gets calm, because then the wind has to sort everything. For tomorrow I expect sun, clouds and one flying sock."
        },
        Places = {
            {Name = "Snowfall Village", Sky = "Wind", Low = -7},
            {Name = "North Ridge", Sky = "Wind", Low = -20},
            {Name = "Cocoa Bay", Sky = "Wind", Low = -4},
            {Name = "Frozen Lake", Sky = "Clear", Low = -13},
            {Name = "Pine Crossing", Sky = "Wind", Low = -8}
        }
    },
    {
        Title = "SUN TOMORROW. DO NOT PANIC",
        Lines = {
            "I have unusual news. Tomorrow we get sun, for almost one hour. It is large, yellow and warm. Please do not be afraid. It was here before.",
            "Snowmen should stay in the shade and think of something cold. In the evening the snow is back. It only went out to get more snow."
        },
        Places = {
            {Name = "Snowfall Village", Sky = "Clear", Low = -3},
            {Name = "North Ridge", Sky = "Clear", Low = -16},
            {Name = "Cocoa Bay", Sky = "Clear", Low = 0},
            {Name = "Frozen Lake", Sky = "Cloud", Low = -10},
            {Name = "Pine Crossing", Sky = "Snow", Low = -6}
        }
    },
    {
        Title = "THE ICICLES ARE RIPE",
        Lines = {
            "The icicles on Mill Street are ripe. They are long, clear, and they sound nice in the wind. Look at them, but do not stand below them. They are bad at holding on.",
            "The night brings small flakes and large yawns. From nine o'clock it is officially too late for one more cup of coffee. I had two."
        },
        Places = {
            {Name = "Snowfall Village", Sky = "Clear", Low = -11},
            {Name = "North Ridge", Sky = "Snow", Low = -21},
            {Name = "Cocoa Bay", Sky = "Cloud", Low = -5},
            {Name = "Frozen Lake", Sky = "Clear", Low = -15},
            {Name = "Pine Crossing", Sky = "Cloud", Low = -10}
        }
    },
    {
        Title = "SNOW FROM THE LEFT",
        Lines = {
            "From the left side of the map comes snow. From the right side comes also snow. They meet over the village at ten, and they have a lot to talk about.",
            "Tomorrow both of them are still here, and they brought friends. So put your shovel next to the door. Put a chair next to the shovel. You will need it."
        },
        Places = {
            {Name = "Snowfall Village", Sky = "Snow", Low = -8},
            {Name = "North Ridge", Sky = "Snow", Low = -19},
            {Name = "Cocoa Bay", Sky = "Snow", Low = -4},
            {Name = "Frozen Lake", Sky = "Snow", Low = -12},
            {Name = "Pine Crossing", Sky = "Snow", Low = -9}
        }
    }
}

return Forecasts