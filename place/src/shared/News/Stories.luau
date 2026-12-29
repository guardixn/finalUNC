--!strict
local Types = require(script.Parent.Types)

local Stories: {Types.Story} = {
    {
        Title = "CAT RUNS FOR MAYOR",
        Tag = "VILLAGE HALL",
        Picture = "Cat",
        Tint = Color3.fromRGB(176, 74, 74),
        Lines = {
            "A gray cat named Mister Whiskerton is running for mayor of Snowfall Village. His plan has only one point. Every empty box must stay open, day and night.",
            "In the first debate he sat on the microphone for eleven minutes. Experts call it his best speech so far. Voters say he listens well, and that he only knocks over the small cups."
        }
    },
    {
        Title = "SLED GOES FOR A RIDE ALONE",
        Tag = "BIG HILL",
        Picture = "Sled",
        Tint = Color3.fromRGB(64, 118, 168),
        Field = "Carl",
        Lines = {
            "A red sled left the top of Big Hill this morning without a driver. Witnesses say that it looked happy. Our reporter Carl Drift is at the bottom of the hill.",
            "Thank you. The sled has passed me three times now, and nobody knows how it gets back up. The owner asks you to stay calm and to wave. It likes it when you wave."
        }
    },
    {
        Title = "SECRET TUNNEL ENDS IN COOKIE ROOM",
        Tag = "TOY FACTORY",
        Picture = "Gingerbread",
        Tint = Color3.fromRGB(150, 98, 52),
        Lines = {
            "Workers in the toy factory found a tunnel that leads straight to the cookie room. It is forty meters long, it has a carpet, and it is very clean.",
            "The elves say that they know nothing about it. They said this with full mouths. The tunnel will be closed as soon as somebody finds out where all the crumbs end."
        }
    },
    {
        Title = "GOOSE TAKES OVER TRAFFIC CONTROL",
        Tag = "PINE CROSSING",
        Picture = "Goose",
        Tint = Color3.fromRGB(52, 96, 150),
        Field = "Carl",
        Lines = {
            "A goose now controls the traffic at Pine Crossing. She has no training and no mercy, and the road has never been so quiet. Carl, is it safe to stand there?",
            "No. Drivers who go too fast get a long look. Drivers who go too slow get a longer one. The village gave her a hat and a whistle. She already ate one whistle."
        }
    },
    {
        Title = "COCOA PIPE BREAKS ON MILL STREET",
        Tag = "COCOA BAY",
        Picture = "Mug",
        Tint = Color3.fromRGB(132, 78, 48),
        Breaking = true,
        Field = "Carl",
        Lines = {
            "This just came in. A pipe at the cocoa factory broke, and Mill Street is now a warm chocolate river. Nobody is hurt. Everybody is sticky.",
            "The fire brigade is here, and they brought spoons. They say that the work can take weeks. They look very happy about it. I lost two buttons, and I would do it again."
        }
    },
    {
        Title = "MOOSE RETURNS BOOK 19 YEARS LATE",
        Tag = "LIBRARY",
        Picture = "Moose",
        Tint = Color3.fromRGB(70, 120, 84),
        Lines = {
            "A moose brought a library book back today. It was nineteen years late. The title of the book is How To Be On Time.",
            "The librarian did not ask for a fee, because the moose was standing on her foot. He was very sorry. Then he borrowed part two, and he promised to read faster."
        }
    },
    {
        Title = "YETI TIRED OF BLURRY PHOTOS",
        Tag = "NORTH RIDGE",
        Picture = "Yeti",
        Tint = Color3.fromRGB(72, 132, 160),
        Field = "Carl",
        Lines = {
            "The yeti of North Ridge asks all hikers to clean their cameras. He says that he looks much better than in the photos of the last eighty years. Carl went to see him.",
            "He made tea and showed me his good side. It is the left one. Free portraits start on Sunday. Please bring your own scarf. If he likes it, it becomes his scarf."
        }
    },
    {
        Title = "SNOW GLOBE CONTROLS THE WEATHER",
        Tag = "SCIENCE",
        Picture = "Globe",
        Tint = Color3.fromRGB(94, 88, 168),
        Lines = {
            "Scientists found a small snow globe that shows our village. When you shake the globe, it snows outside. When you tap it, everybody looks up.",
            "The globe is now in a very soft box. The scientists ask the night guard to stop juggling. They believe that this also explains the storm on Tuesday."
        }
    },
    {
        Title = "1000 LOST MITTENS FIND A HOME",
        Tag = "GOOD NEWS",
        Picture = "Mittens",
        Tint = Color3.fromRGB(168, 66, 84),
        Lines = {
            "The club for lost left mittens reached its goal today. It now has one thousand members. All right mittens are invited to a big dance on Saturday.",
            "So far, eleven pairs found each other again. One pair had two different colors. They said that they do not care, and that it is warm, and that this is what counts."
        }
    },
    {
        Title = "OWL COMPLAINS ABOUT THE DAY",
        Tag = "FOREST",
        Picture = "Owl",
        Tint = Color3.fromRGB(104, 74, 140),
        Lines = {
            "An owl has complained about the noise of the day. He says that the other birds start work at five in the morning, and that they also sing about it.",
            "The birds offered to sing a very quiet song in the last hour of the night. The owl tested it and fell asleep in the middle. Both sides call this a success."
        }
    },
    {
        Title = "SAME FISH CAUGHT FOR THE NINTH TIME",
        Tag = "FROZEN LAKE",
        Picture = "Fish",
        Tint = Color3.fromRGB(46, 128, 138),
        Field = "Carl",
        Lines = {
            "A man on the frozen lake caught the same fish for the ninth time today. By now they greet each other by name. Carl Drift met both of them.",
            "The name of the fish is Gerald, and he likes the company. The man brings a chair, a blanket and the news from the land. Gerald brings nothing, but he listens."
        }
    },
    {
        Title = "TOWN CLOCK CUCKOO ON VACATION",
        Tag = "MAIN SQUARE",
        Picture = "Clock",
        Tint = Color3.fromRGB(122, 90, 54),
        Lines = {
            "The cuckoo of the town clock took one week off. Since then, nobody knows what time it is. We think that this is the evening news.",
            "The baker opens when he smells bread. School ends when the children say so. The cuckoo sent a postcard from the beach. There is only one word on it. It says coo."
        }
    },
    {
        Title = "SQUIRRELS OPEN THEIR FIRST BANK",
        Tag = "MONEY",
        Picture = "Squirrel",
        Tint = Color3.fromRGB(64, 124, 92),
        Lines = {
            "The first bank for squirrels opened this morning. You can pay in nuts, and you get your interest in slightly smaller nuts.",
            "By noon the bank had four thousand customers, and no idea where it buried their savings. The director asks for patience until spring. He also asks for a shovel."
        }
    },
    {
        Title = "REINDEER PASSES FLYING TEST",
        Tag = "AIR TRAFFIC",
        Picture = "Reindeer",
        Tint = Color3.fromRGB(58, 100, 162),
        Field = "Carl",
        Lines = {
            "A young reindeer passed his flying test today, on the fourth try. The first three tries all ended in the same tree. Carl is at the airfield.",
            "The tree has asked for a helmet. The reindeer will start with short trips to the bakery, and he promises to use the door. Please keep your windows closed until Friday."
        }
    },
    {
        Title = "LIGHT SNOW, HEAVY PIANO",
        Tag = "WEATHER OFFICE",
        Picture = "Piano",
        Tint = Color3.fromRGB(78, 84, 120),
        Lines = {
            "The weather office says sorry for Monday. It promised light snow, and we got a piano. It fell out of the balloon of the village orchestra.",
            "The piano landed softly in a snow bank, and it is still in tune. Children now have their music lessons on the hill. The orchestra asks if anybody has seen a drummer."
        }
    },
    {
        Title = "SNAIL RACE HAS A LEADER",
        Tag = "SPORTS",
        Picture = "Snail",
        Tint = Color3.fromRGB(170, 88, 46),
        Lines = {
            "The winter snail race began in November, and today we have a leader. Her name is Turbo, and she has almost reached the first flag.",
            "Fans camp next to the track with soup. The race should end in April. Second place goes to a small stone that rolled a little. The snails want a video check."
        }
    },
    {
        Title = "ALL MISSING SOCKS FOUND",
        Tag = "MYSTERY SOLVED",
        Picture = "Socks",
        Tint = Color3.fromRGB(150, 72, 130),
        Breaking = true,
        Lines = {
            "The great sock mystery is solved. All missing socks were found behind one single dryer. They sat in a circle and were telling stories.",
            "They have a small village there, with a school and a choir. We agreed to visit them on weekends only. The leader of the socks is striped, and he is very polite."
        }
    },
    {
        Title = "ICE HOTEL GETS FIRST BAD REVIEW",
        Tag = "TRAVEL",
        Picture = "Hotel",
        Tint = Color3.fromRGB(60, 126, 170),
        Lines = {
            "The ice hotel got its first bad review. A guest wrote that the bed was cold, the soup was cold, and that the shower was more of a slide.",
            "The hotel sent a friendly answer. It offered a second blanket, a hot soup, and one more look at the name of the hotel. The guest has booked again for next year."
        }
    },
    {
        Title = "CROW BORROWS THE CHRISTMAS STAR",
        Tag = "MAIN SQUARE",
        Picture = "Crow",
        Tint = Color3.fromRGB(150, 116, 44),
        Lines = {
            "The star of the big Christmas tree was gone for one hour tonight. Then somebody saw it on the head of a very proud crow.",
            "She gave it back after long talks and two cookies. She may wear it again on her birthday. We asked when that is. She says that her birthday is every Friday."
        }
    },
    {
        Title = "TOY TRAIN TWO SECONDS LATE",
        Tag = "THE BIG CABIN",
        Picture = "Train",
        Tint = Color3.fromRGB(170, 62, 58),
        Lines = {
            "The toy train in the big cabin was two seconds late today. The passengers, most of them bears, are upset. One of them had an important nap.",
            "The railway blames a cookie on the tracks. The cookie was removed by mouth. All trains are on time again, and they go in a circle, as always."
        }
    },
    {
        Title = "SOFA SWALLOWS THIRD PHONE",
        Tag = "THE BIG CABIN",
        Picture = "Sofa",
        Tint = Color3.fromRGB(76, 122, 78),
        Lines = {
            "A sofa in the big cabin has swallowed its third phone this week. Experts say that you must never put your hand between the cushions. Send a friend.",
            "A rescue team found two phones, nine coins, one spoon and a very old raisin. The raisin asked us to turn off the light. The sofa has no comment, but it burped."
        }
    },
    {
        Title = "ROBOT CANNOT STOP BAKING",
        Tag = "BAKERY",
        Picture = "Robot",
        Tint = Color3.fromRGB(176, 112, 48),
        Breaking = true,
        Field = "Carl",
        Lines = {
            "This just came in. The new robot in the bakery was told to make a few buns. It has now made eleven thousand, and it is not tired. Carl, where are you?",
            "I am in the bakery. To be exact, I am under it. The robot is friendly, but nobody taught it the word enough. Please come and eat. Bring butter. Bring your neighbors."
        }
    },
    {
        Title = "DOG DELIVERS EVERY NEWSPAPER",
        Tag = "GOOD NEWS",
        Picture = "Dog",
        Tint = Color3.fromRGB(140, 92, 60),
        Lines = {
            "A dog named Biscuit delivered all the newspapers of the village before breakfast. He was very fast. He delivered all of them to one single garden.",
            "It is his own garden. He has read most of them by now, and he is worried about the price of bones. You can pick up your copy between two naps."
        }
    },
    {
        Title = "BIG CABIN COMPUTER ASKS FOR COOKIES",
        Tag = "TECHNOLOGY",
        Picture = "Computer",
        Tint = Color3.fromRGB(58, 122, 82),
        Lines = {
            "A brave tester sat down at the old computer in the big cabin today and pressed the start button. The score went up, and so did all eyebrows in the room.",
            "The computer explains that partial means almost, and that broken means please call your developer. It also asked for a cookie. It wants the kind that you can eat."
        }
    },
    {
        Title = "SNOW PLOW GETS A NAME",
        Tag = "ROADS",
        Picture = "Plow",
        Tint = Color3.fromRGB(186, 104, 36),
        Lines = {
            "The children of the village chose a name for the new snow plow. In second place was Steve. The winner is Sir Plows A Lot.",
            "Sir Plows A Lot starts work at four in the morning and hums while he drives. Please do not build snowmen on the road. He stops for each one and says hello."
        }
    },
    {
        Title = "BIGGEST SNOWBALL GETS MAIL",
        Tag = "BIG HILL",
        Picture = "Ball",
        Tint = Color3.fromRGB(70, 110, 176),
        Field = "Carl",
        Lines = {
            "The biggest snowball of the year is now taller than the village hall. It began as a small joke between two brothers. Carl Drift is next to it.",
            "It has its own address, and yesterday it got a birthday card. The brothers want to roll it to the lake, but nobody remembers which side is the front. I call him uncle."
        }
    },
    {
        Title = "SNOWMAN TESTS THE NEW SAUNA",
        Tag = "HEALTH",
        Picture = "Snowman",
        Tint = Color3.fromRGB(168, 84, 60),
        Field = "Carl",
        Lines = {
            "The new sauna opened today, and one of the first guests was a snowman. It was our own reporter. Carl, how do you feel?",
            "Very relaxed. I went in as a man, and I came out in two buckets. My friends built me again before lunch. Five stars. My nose is now on the other side, but I like it."
        }
    },
    {
        Title = "PENGUIN ORDERS ICE CREAM IN A STORM",
        Tag = "FOOD",
        Picture = "Penguin",
        Tint = Color3.fromRGB(72, 104, 170),
        Lines = {
            "A penguin ordered ice cream in the middle of the storm last night. The owner of the shop had to dig her way to the freezer. She was very surprised.",
            "The penguin took three scoops of fish and one of lemon. He said that a warm drink is only for summer. We asked our weather desk about it. The weather desk is him."
        }
    }
}

return Stories