--!strict
local Types = require(script.Parent.Types)

local Lost: {Types.Story} = {
    {
        Title = "TWO LEFT SKIS",
        Tag = "COUNTER THREE",
        Picture = "Chest",
        Tint = Color3.fromRGB(124, 92, 58),
        Lines = {
            "Good evening from counter three. Today we found one ski. It is a left ski. Yesterday we also found one. It was also a left ski. Somebody out there is going in circles.",
            "Please pick them up. Bring your two right skis, so we know that they are yours. We close at six, or when the cheese is finished."
        }
    },
    {
        Title = "UMBRELLA FOUND, RAIN MISSING",
        Tag = "MAIN SQUARE",
        Picture = "Umbrella",
        Tint = Color3.fromRGB(88, 104, 74),
        Lines = {
            "This yellow umbrella was on the main square. It has not rained here since October. So we are looking for a person who believes in things.",
            "If it is yours, please tell us the color. I know, I just said it. I am new at this. Please just come."
        }
    },
    {
        Title = "ONE SHADOW, SIZE LARGE",
        Tag = "BEHIND THE BAKERY",
        Picture = "Magnifier",
        Tint = Color3.fromRGB(72, 104, 128),
        Lines = {
            "Somebody brought us a shadow this morning. Size large, dark, in good condition. It stood behind the bakery and waited for somebody.",
            "We put it next to the lamp, so it is not alone. If you feel a bit light since Monday, please call us."
        }
    },
    {
        Title = "A KEY FOR NOTHING",
        Tag = "TOWN HALL",
        Picture = "Cat",
        Tint = Color3.fromRGB(124, 92, 58),
        Lines = {
            "We have a large golden key. It does not fit any door in the village. We tried all of them, and we met very nice people.",
            "The cat says that it opens the fridge. We do not believe the cat. We tried it anyway. It does not. The cat had to be sure."
        }
    },
    {
        Title = "ONE SNEEZE IN A JAR",
        Tag = "SCHOOL",
        Picture = "Jar",
        Tint = Color3.fromRGB(88, 104, 74),
        Lines = {
            "A child brought us a jar with a sneeze in it. It belongs to the grandfather. He lost it in the middle of a sentence.",
            "The lid stays closed. Is there somebody in your house who looks surprised since Sunday? Please tell him that we have it."
        }
    },
    {
        Title = "END OF A SONG IS MISSING",
        Tag = "MILL STREET",
        Picture = "Piano",
        Tint = Color3.fromRGB(72, 104, 128),
        Lines = {
            "A woman lost the end of a song. It goes la, la, la, and then there was something with a pine cone. She hums it for nine days now. So do we.",
            "If you have the end, please bring it quickly. The whole office is humming. The stamp machine, too."
        }
    },
    {
        Title = "MITTEN LOOKS FOR A COLD HAND",
        Tag = "BIG HILL",
        Picture = "Mittens",
        Tint = Color3.fromRGB(124, 92, 58),
        Lines = {
            "This mitten is looking for a child with one cold hand. It is soft, it is honest, and it likes long walks in pockets.",
            "It was here last winter, too. We think that it runs away on purpose. It likes the trip, and it knows that somebody comes."
        }
    },
    {
        Title = "SNOW ANGEL WITHOUT AN OWNER",
        Tag = "BEHIND THE SCHOOL",
        Picture = "Snowflake",
        Tint = Color3.fromRGB(88, 104, 74),
        Lines = {
            "Somebody left a snow angel on the hill behind the school. It is very well made. It has wings, boots and a small hole from a phone.",
            "The phone is here. The angel stays outside, because it does not fit through our door. And maybe it only wants to look at the stars."
        }
    }
}

return Lost