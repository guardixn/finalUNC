--!strict
local Types = require(script.Parent.Types)

local Tech: {Types.Story} = {
    {
        Title = "WHAT IS A FRAME?",
        Tag = "GAMES",
        Picture = "Computer",
        Tint = Color3.fromRGB(30, 104, 128),
        Lines = {
            "A game is a very fast flip book. Many computers draw sixty pictures in a second. So each picture has about seventeen thousandths of a second to get ready.",
            "In this time, the game moves the snow, the train and your hat. If a picture is late, you see a small jump. People call it lag. It is never my fault."
        }
    },
    {
        Title = "BITS AND BYTES",
        Tag = "BASICS",
        Picture = "Alarm",
        Tint = Color3.fromRGB(64, 78, 160),
        Lines = {
            "A bit is the smallest piece of information. It is yes or no, like a light switch. Eight of them together are one byte. With eight switches, you can make two hundred and fifty six patterns.",
            "My name is Byte, so I am eight switches in a row. On good days, all of them are on."
        }
    },
    {
        Title = "CLIENT AND SERVER",
        Tag = "ONLINE GAMES",
        Picture = "Servers",
        Tint = Color3.fromRGB(24, 120, 96),
        Lines = {
            "An online game has two sides. The server knows what is true. Your computer shows you a nice picture of it, and it tells the server what you want to do.",
            "A good server never believes everything. If your computer says that you have one million cookies, the server counts them itself. The server is like my mother."
        }
    },
    {
        Title = "THE RUBBER DUCK TRICK",
        Tag = "FINDING BUGS",
        Picture = "Duck",
        Tint = Color3.fromRGB(104, 72, 150),
        Lines = {
            "If your code does not work, explain it to a rubber duck, step by step. Programmers really do this. While you talk, you often hear the mistake yourself.",
            "The duck does not need a computer, and it never laughs. Do not use a goose. A goose has opinions."
        }
    },
    {
        Title = "GUESS A NUMBER IN 7 QUESTIONS",
        Tag = "SEARCHING",
        Picture = "Magnifier",
        Tint = Color3.fromRGB(30, 104, 128),
        Lines = {
            "Think of a number from one to one hundred. I can find it with seven questions. I always ask about the middle, so each answer removes half of the rest.",
            "For one million numbers I need only twenty questions. It is called binary search. It also works with a dictionary, if you still have one under a table."
        }
    },
    {
        Title = "COMPUTERS CANNOT ROLL DICE",
        Tag = "RANDOM NUMBERS",
        Picture = "Dice",
        Tint = Color3.fromRGB(64, 78, 160),
        Lines = {
            "On its own, a program cannot roll real dice. It starts with a number that is called a seed, and then it calculates. The same seed always gives the same list of numbers.",
            "The order of the shows on this channel comes from a seed, too. So all of it was planned. Except for the goose. Nobody planned the goose."
        }
    },
    {
        Title = "0.1 PLUS 0.2 IS NOT 0.3",
        Tag = "NUMBERS",
        Picture = "Cake",
        Tint = Color3.fromRGB(24, 120, 96),
        Lines = {
            "Ask a computer for zero point one plus zero point two. Often it says zero point three, then a lot of zeros, and then a small four at the end.",
            "The computer only cuts things in halves, and a tenth does not fit. It is like cutting a cake into ten pieces with this rule. There are always crumbs."
        }
    },
    {
        Title = "WHAT IS A HASH?",
        Tag = "SECURITY",
        Picture = "SoupPot",
        Tint = Color3.fromRGB(104, 72, 150),
        Lines = {
            "A computer can make a fingerprint of a text. It is one short number, and the same text always gives the same one. Change one letter, and the fingerprint is completely different.",
            "You cannot go back from the fingerprint to the text. It is like soup. You can make soup from a carrot, but you cannot make a carrot from soup."
        }
    },
    {
        Title = "GAMES ARE MADE OF TRIANGLES",
        Tag = "GRAPHICS",
        Picture = "Bunny",
        Tint = Color3.fromRGB(30, 104, 128),
        Lines = {
            "Look at a round apple in a game. It is not round. It is made of many small flat triangles, and so is almost everything else.",
            "The view in the big cabin has a few hundred thousand of them. I counted them once. Then somebody moved, and I was very happy to start again."
        }
    },
    {
        Title = "THE COOKIE JAR TRICK",
        Tag = "SPEED",
        Picture = "Cookies",
        Tint = Color3.fromRGB(64, 78, 160),
        Lines = {
            "Why does a page often open faster the second time? Because your computer keeps a copy close by. This is called a cache.",
            "It is like a cookie jar. The shop is far away, but the jar is next to the sofa. The only hard part is to know when the cookies are too old."
        }
    },
    {
        Title = "WHAT DOES A TEST DO?",
        Tag = "TESTING",
        Picture = "Trophy",
        Tint = Color3.fromRGB(24, 120, 96),
        Lines = {
            "A test is a small program that checks another program. It asks a question, and it already knows the right answer. If the answer is wrong, it tells you where to look.",
            "There is a test for the old computer in the big cabin. If it says broken, do not be sad. Now you know where the problem lives."
        }
    },
    {
        Title = "SAVE BEFORE YOU CHANGE",
        Tag = "GOOD HABITS",
        Picture = "Snowman",
        Tint = Color3.fromRGB(104, 72, 150),
        Lines = {
            "Before you change something big, save a copy. Programmers keep all old versions of their work, so they can go back to the one that worked.",
            "Carl Drift has three copies of his carrot. He needed two of them last winter. Be like Carl."
        }
    },
    {
        Title = "A LOOP DOES THE BORING PART",
        Tag = "BASICS",
        Picture = "Train",
        Tint = Color3.fromRGB(30, 104, 128),
        Lines = {
            "If you must do the same thing one hundred times, write it one time and put it in a loop. The computer repeats it, and it never sighs.",
            "But tell it when to stop. A loop without an end runs forever. The toy train in the big cabin is one. It looks happy, but we never asked."
        }
    },
    {
        Title = "WHAT IS A PING?",
        Tag = "ONLINE GAMES",
        Picture = "Letters",
        Tint = Color3.fromRGB(64, 78, 160),
        Lines = {
            "When you click, a message travels to the server and back. The time for the whole trip is called ping. If the server is far away, the trip takes longer.",
            "So if you are late for dinner, you can say that you have a high ping. It does not help. But it sounds good."
        }
    }
}

return Tech