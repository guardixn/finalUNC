--!strict
local Types = require(script.Parent.Types)

local Letters: {Types.Story} = {
    {
        Title = "WE HAVE NO CHIMNEY",
        Tag = "LETTER 1",
        Picture = "House",
        Tint = Color3.fromRGB(48, 112, 74),
        Lines = {
            "A boy from Pine Crossing writes: how do the presents come in when we have no chimney? A good question. I have waited for it for two hundred years.",
            "There is always a way. An open window. A cat door. A little bit of magic. No, I am joking. We have a key. We have all the keys. Good night."
        }
    },
    {
        Title = "I KNOW WHAT IS IN MY PRESENT",
        Tag = "LETTER 2",
        Picture = "Mittens",
        Tint = Color3.fromRGB(156, 56, 56),
        Lines = {
            "A girl from Mill Street writes: I already know what is in one of my presents. What now? Dear girl, this happens to everybody. It happened to me in sixteen hundred and twelve.",
            "Here is the elf rule. If you look one time, you must be surprised two times. Practice the face in a mirror. This is mine. It has been like this since then."
        }
    },
    {
        Title = "MY SNOWMAN DOES NOT ANSWER",
        Tag = "LETTER 3",
        Picture = "Snowman",
        Tint = Color3.fromRGB(150, 116, 44),
        Lines = {
            "A listener writes: I say good morning to my snowman every day, and he never answers. What do I do wrong? Nothing. He is thinking.",
            "Snowmen are very careful speakers. Some of them say one word in their whole life. Mostly it is oh. And mostly it is in March."
        }
    },
    {
        Title = "HOW MANY COOKIES ARE TOO MANY?",
        Tag = "LETTER 4",
        Picture = "Cookies",
        Tint = Color3.fromRGB(48, 112, 74),
        Lines = {
            "A reader writes: how many cookies are too many? Elves have studied this for centuries. The answer is always one more than you have in your hand.",
            "So you are always safe. If your tummy hurts, count again, but more slowly. And leave one for the mouse. She works late."
        }
    },
    {
        Title = "MY SISTER SNORES",
        Tag = "LETTER 5",
        Picture = "Alarm",
        Tint = Color3.fromRGB(156, 56, 56),
        Lines = {
            "Somebody from Cocoa Bay writes: my sister snores like a sled on small stones. What helps? Dear friend, I share a room with eleven elves. I know everything about this.",
            "Give each snore a name. After ten names you are asleep. My favorite is Walter. Walter comes at four in the morning."
        }
    },
    {
        Title = "CAN I BECOME AN ELF?",
        Tag = "LETTER 6",
        Picture = "Elf",
        Tint = Color3.fromRGB(150, 116, 44),
        Lines = {
            "A child asks: can I become an elf? Of course. You need warm socks and a small hammer, and you must be able to keep a secret.",
            "Here is the first exam. Do something kind, and tell nobody. You told nobody? Then how do I know it? Exactly. You have passed."
        }
    },
    {
        Title = "I AM AFRAID OF THE DARK",
        Tag = "LETTER 7",
        Picture = "Owl",
        Tint = Color3.fromRGB(48, 112, 74),
        Lines = {
            "A small reader writes: I am a little afraid of the dark. Dear friend, so is the dark. This is why it comes to your house in the evening. It does not want to be alone out there.",
            "Put on a small light, so you can see each other. Then you can both sleep. It has worked for me since I was ninety."
        }
    },
    {
        Title = "WHAT DOES A REINDEER WANT?",
        Tag = "LETTER 8",
        Picture = "Reindeer",
        Tint = Color3.fromRGB(156, 56, 56),
        Lines = {
            "Somebody asks: what can I give to a reindeer? Not a scarf. They all have scarves. And not a hat, for reasons that you can see.",
            "Give it a quiet minute. Stand next to it and look in the same direction. After a while it will lean on you. Then you need a strong knee, and a carrot."
        }
    }
}

return Letters