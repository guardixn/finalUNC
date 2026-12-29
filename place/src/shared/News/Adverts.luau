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
    },
    {
        Product = "SELF WARMING SOCKS",
        Slogan = "They are called: feet.",
        Picture = "Socks",
        Tint = Color3.fromRGB(150, 72, 130),
        Price = "PAY ONE, WEAR TWO",
        Text = "Cold feet? Try our self warming socks! Just put your feet in them, and wait. After ten minutes they are warm. How does it work? We do not know. Nobody knows."
    },
    {
        Product = "RENT A SNOWMAN",
        Slogan = "He does not move. He listens.",
        Picture = "Snowman",
        Tint = Color3.fromRGB(44, 128, 92),
        Price = "FREE UNTIL MARCH",
        Text = "Do you need somebody who listens? Rent a snowman! He is quiet, he is polite, and he never looks at his phone. Please keep him away from soup."
    },
    {
        Product = "THE SLOW TRAIN",
        Slogan = "You will arrive. We promise nothing else.",
        Picture = "Train",
        Tint = Color3.fromRGB(170, 62, 58),
        Price = "WINDOW SEATS ONLY",
        Text = "Take the Slow Train! It goes in a circle, and it is never late, because we did not say when. Sit down. Look outside. There is the tree again. How nice."
    },
    {
        Product = "BUN SURPLUS SALE",
        Slogan = "Please. We cannot sleep in here.",
        Picture = "Robot",
        Tint = Color3.fromRGB(176, 112, 48),
        Price = "10 FOR 1. TAKE 20",
        Text = "The bakery has too many buns! Warm buns, round buns, buns on the stairs. Take ten and pay for one. Take twenty, and we carry them for you. Please hurry. He is baking again."
    },
    {
        Product = "DUCK FOR PROGRAMMERS",
        Slogan = "It has heard worse code.",
        Picture = "Duck",
        Tint = Color3.fromRGB(56, 110, 150),
        Price = "NO BATTERIES. NO ADVICE",
        Text = "Is your code broken? Tell the duck! It is yellow, it is calm, and it never says that it works on its own computer. The duck. It listens until you find it yourself."
    },
    {
        Product = "NIGHT LIGHT FOR OWLS",
        Slogan = "It is dark. On purpose.",
        Picture = "Owl",
        Tint = Color3.fromRGB(72, 66, 140),
        Price = "WITH AN OFF SWITCH ONLY",
        Text = "Are you an owl? Is the night too bright? Our night light makes it a little darker. Soft, quiet and completely black. Now also for moles."
    },
    {
        Product = "USED FOG",
        Slogan = "Almost new. You will not see the difference.",
        Picture = "Lightning",
        Tint = Color3.fromRGB(88, 104, 128),
        Price = "ONE BAG IS ONE VALLEY",
        Text = "Do you have a view that you do not like? Put some fog on it! We clean every fog by hand. One bag is enough for a valley, or for one very private garden."
    }
}

return Adverts