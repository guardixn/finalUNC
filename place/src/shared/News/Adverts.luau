--!strict
local Types = require(script.Parent.Types)

local Adverts: {Types.Advert} = {
    {
        Product = "TINY SHOVEL",
        Slogan = "It takes longer. But look at it.",
        Picture = "Shovel",
        Tint = Color3.fromRGB(196, 58, 64),
        Price = "ONLY 3 ACORNS",
        Text = "Are you tired of big, heavy snow shovels? Try the Tiny Shovel! It takes forty times longer. But look at it. Look how cute it is."
    },
    {
        Product = "ENDLESS SCARF",
        Slogan = "Warm neck. Warm house. Warm street.",
        Picture = "Scarf",
        Tint = Color3.fromRGB(44, 128, 92),
        Price = "PRICE PER KILOMETER",
        Text = "Is your scarf too short? The Endless Scarf has no end. We looked. Warm neck, warm house, warm street. Please start on the left side."
    },
    {
        Product = "THE POLITE ALARM",
        Slogan = "It does not want to bother you.",
        Picture = "Alarm",
        Tint = Color3.fromRGB(66, 96, 178),
        Price = "NOW WITH A SMALLER BELL",
        Text = "Other alarm clocks are loud. The Polite Alarm whispers one time, and then it goes back to sleep, too. The Polite Alarm. You were late anyway."
    },
    {
        Product = "MOOSE MOUSSE",
        Slogan = "Big hair. Bigger antlers.",
        Picture = "Mousse",
        Tint = Color3.fromRGB(168, 122, 40),
        Price = "NOT TESTED ON GEESE",
        Text = "Wind in your antlers? Not with Moose Mousse! One small drop holds for the whole winter. Big hair, bigger antlers. Do not use it near doors."
    },
    {
        Product = "SNOW IN A JAR",
        Slogan = "100% snow. Later: 100% water.",
        Picture = "Jar",
        Tint = Color3.fromRGB(56, 138, 176),
        Price = "BUY 1, GET ALL OUTSIDE FREE",
        Text = "Do you miss the snow when you are inside? Get Snow In A Jar! Fresh, white and very quiet. Keep it frozen. Or do not, and enjoy a glass of water."
    }
}

return Adverts