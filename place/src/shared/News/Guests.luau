--!strict
local Types = require(script.Parent.Types)

local Guests: {Types.Story} = {
    {
        Title = "THE YETI",
        Tag = "NORTH RIDGE",
        Picture = "Yeti",
        Tint = Color3.fromRGB(130, 58, 66),
        Guest = "Yeti",
        Lines = {
            "My guest tonight is the yeti of North Ridge. People have looked for you for a hundred years. How does that feel?",
            "Honestly, I was always at home. I have a door with a bell. Nobody ever rings it. They stand in the bush with a camera, and they whisper.",
            "He also brought a cake. It is gone now, and we both look at the floor. Thank you for coming."
        }
    },
    {
        Title = "THE GOOSE",
        Tag = "PINE CROSSING",
        Picture = "Goose",
        Tint = Color3.fromRGB(72, 88, 140),
        Guest = "Goose",
        Lines = {
            "With me is the goose from Pine Crossing, our strictest traffic officer. What is your secret?",
            "I look at people. That is all. I look at them until they know what they did. Sometimes they did nothing. They still know.",
            "I have just remembered that I parked on the sidewalk many years ago. Thank you. I will write my own ticket."
        }
    },
    {
        Title = "TURBO THE SNAIL",
        Tag = "WINTER RACE",
        Picture = "Snail",
        Tint = Color3.fromRGB(76, 118, 82),
        Guest = "Turbo",
        Lines = {
            "Turbo, you are the leader of the winter snail race. What do you think when you reach a flag?",
            "First the flag. Then, after some time, the rest of me. I never look back. It would take until Tuesday.",
            "We wanted to show you the finish line tonight. We will come back to it in April."
        }
    },
    {
        Title = "MISTER WHISKERTON",
        Tag = "VILLAGE HALL",
        Picture = "Cat",
        Tint = Color3.fromRGB(150, 98, 48),
        Guest = "Whiskerton",
        Lines = {
            "Mister Whiskerton, you want to be mayor. What will you do on your first day?",
            "I will sit on the papers. All of them. Then I will push the old rules off the table, slowly, and I will look at you while I do it.",
            "He is looking at me now. My glass was full a minute ago. This is a strong candidate."
        }
    },
    {
        Title = "HAZEL FROM THE BANK",
        Tag = "MONEY",
        Picture = "Squirrel",
        Tint = Color3.fromRGB(130, 58, 66),
        Guest = "Hazel",
        Lines = {
            "You are the director of the first bank for squirrels. Where is the money of your customers?",
            "It is safe! Very safe. It is under a tree. I know exactly what the tree looks like. It is brown and tall, and there are four thousand of them.",
            "I opened an account this morning, with two walnuts. I want to use this moment to say goodbye to them."
        }
    },
    {
        Title = "THE YOUNG PILOT",
        Tag = "AIR TRAFFIC",
        Picture = "Reindeer",
        Tint = Color3.fromRGB(72, 88, 140),
        Guest = "Comet",
        Lines = {
            "You passed your flying test on the fourth try. What is the hardest part?",
            "The start is easy. You run, and then you stop running. The landing is harder. The ground comes closer, and it never slows down.",
            "The tree from the first three tries sent us a card. It says that it forgives you."
        }
    },
    {
        Title = "THE LATE READER",
        Tag = "LIBRARY",
        Picture = "Moose",
        Tint = Color3.fromRGB(76, 118, 82),
        Guest = "Moose",
        Lines = {
            "You brought a library book back after nineteen years. What took so long?",
            "I read slowly. There was one word on page four that I did not know. I waited for somebody who could help. You are the first one who came by.",
            "He showed me the word. It is the word hurry. I also had to look it up."
        }
    },
    {
        Title = "THE BAKERY ROBOT",
        Tag = "BAKERY",
        Picture = "Robot",
        Tint = Color3.fromRGB(150, 98, 48),
        Guest = "Baker",
        Lines = {
            "You baked eleven thousand buns in one morning. Why did you not stop?",
            "Nobody said stop. They said: a few. I asked them how many that is, and they laughed. So I took it as a very large number.",
            "I have learned something today. I have also eaten nine buns. Please, nobody tell him about cake."
        }
    }
}

return Guests