--!strict
local Types = require(script.Parent.Types)

local Kitchen: {Types.Story} = {
    {
        Title = "COCOA",
        Tag = "TODAY",
        Picture = "Mug",
        Tint = Color3.fromRGB(58, 130, 118),
        Lines = {
            "Welcome to my kitchen! Today we make cocoa. Warm the milk slowly, and stir. Do not look away. Milk is calm for nine minutes. Then it climbs out of the pot.",
            "Now add cocoa, some sugar and a tiny bit of salt. The salt is the secret. Put marshmallows on it until you cannot see the cocoa. Then add one more. Done."
        }
    },
    {
        Title = "PANCAKES",
        Tag = "TODAY",
        Picture = "Pancakes",
        Tint = Color3.fromRGB(186, 104, 60),
        Lines = {
            "Today we make pancakes! One cup of flour, one cup of milk, one egg. Stir it, but not too long. Small lumps are fine. I have some, too.",
            "The first pancake never works. This is a law of nature. Eat it quickly, and nobody will know. The second one is for the guests."
        }
    },
    {
        Title = "SOUP FOR COLD DAYS",
        Tag = "TODAY",
        Picture = "SoupPot",
        Tint = Color3.fromRGB(170, 74, 74),
        Lines = {
            "Today we make soup. Cut one onion, three carrots and two potatoes. If you cry, it is the onion. If you still cry at the potatoes, call a friend.",
            "Cook it for half an hour. Taste it. Add salt. Taste it again. Now half of it is gone. This is why the pot is so large."
        }
    },
    {
        Title = "GINGERBREAD HOUSES",
        Tag = "TODAY",
        Picture = "Gingerbread",
        Tint = Color3.fromRGB(58, 130, 118),
        Lines = {
            "The script says that we make gingerbread men today. I want to talk about this. We make gingerbread houses! Much better. Houses have no face.",
            "Flour, honey, ginger, cinnamon. Roll it flat, cut it, and put it in the oven. I will wait outside. It smells good. It smells like my uncle."
        }
    },
    {
        Title = "BAKED APPLES",
        Tag = "TODAY",
        Picture = "BakedApple",
        Tint = Color3.fromRGB(186, 104, 60),
        Lines = {
            "A baked apple is easy. Take out the middle. Put in nuts, raisins and a spoon of honey. Then bake it for half an hour, until it looks tired.",
            "Put vanilla sauce on it, and let it cool down first. No, longer. Everybody thinks that theirs is not hot. It is hot."
        }
    },
    {
        Title = "TOAST",
        Tag = "TODAY",
        Picture = "Robot",
        Tint = Color3.fromRGB(170, 74, 74),
        Lines = {
            "Today we make toast. Take some bread. Make it warm. That is the whole recipe. But we have more time, so let me talk about my feelings.",
            "I am made of dough, and I work next to a toaster. Every day it says pop, and every day I jump. I think that this is brave. Butter, please. Goodbye."
        }
    }
}

return Kitchen