--!strict
local Types = require(script.Parent.Types)

local Events: {[string]: Types.Event} = {
    Meteors = {
        Length = 46,
        Title = "SHOOTING STARS OVER THE LAKE",
        Tag = "THE SKY",
        Anchor = "Juniper",
        Tint = Color3.fromRGB(64, 92, 158),
        Announcement = "We interrupt our program. In a few seconds, a shower of shooting stars comes over the lake. Please go to a window, and have your wishes ready.",
        Reports = {
            {
                At = 1.5,
                Text = "Good evening from the lake. There they are! One, two, five. I wished for a longer scarf, and for a nose that stays on."
            },
            {
                At = 24,
                Text = "You can wish as often as you like. Small wishes arrive faster, they say. Oh, that one was big!"
            }
        },
        After = {
            {
                Title = "WISH OFFICE IS COMPLETELY FULL",
                Tag = "WISHES",
                Picture = "Letters",
                Tint = Color3.fromRGB(64, 92, 158),
                Lines = {
                    "After the shooting stars tonight, the wish office has a lot of work. It got nine thousand wishes in one minute. Most of them are about puppies.",
                    "The office begins with the smallest wish. Five more minutes of sleep was done at once. The dragon will take some time."
                }
            },
            {
                Title = "STAR LANDS IN A BOWL OF SOUP",
                Tag = "MILL STREET",
                Picture = "SoupPot",
                Tint = Color3.fromRGB(64, 92, 158),
                Lines = {
                    "One of the shooting stars from tonight ended in a bowl of soup on Mill Street. Nobody is hurt. The soup is now very warm, and it glows a little.",
                    "The cook wants to keep it, because it saves a candle. Scientists are on the way. They bring spoons."
                }
            }
        },
        Ticker = {
            "Wish office asks for patience, and for a bigger mailbox",
            "Shooting star says it was only in a hurry"
        }
    },
    Aurora = {
        Length = 58,
        Title = "THE BIG NORTHERN LIGHTS",
        Tag = "THE SKY",
        Anchor = "Magnus",
        Tint = Color3.fromRGB(46, 128, 110),
        Announcement = "This is breaking news from above. In a few seconds, the northern lights get very bright. It is free, and you do not need a ticket. You only need a window.",
        Reports = {
            {
                At = 1.5,
                Text = "I stand right under it, and I am green. The lake is green, too. It moves like a curtain in a very slow wind."
            },
            {
                At = 30,
                Text = "Now there is some purple. We asked for purple last week, and somebody up there took a note. Nobody here says a word. That is nice."
            }
        },
        After = {
            {
                Title = "SKY GETS FOUR MINUTES OF APPLAUSE",
                Tag = "THE SKY",
                Picture = "Penguin",
                Tint = Color3.fromRGB(46, 128, 110),
                Lines = {
                    "After the great northern lights tonight, the whole village clapped for four minutes. The sky did not come back for a bow. It is a little shy.",
                    "Our weather penguin wrote a letter to say thank you, in green ink. He signed it three times, because his wing slipped."
                }
            },
            {
                Title = "SNOWMAN IS STILL A LITTLE GREEN",
                Tag = "HEALTH",
                Picture = "Snowman",
                Tint = Color3.fromRGB(46, 128, 110),
                Lines = {
                    "Since the northern lights, one snowman at the lake is still a little green. He says that he feels fine, and that he likes peppermint now.",
                    "The doctor looked at him and saw a snowman. That is not her field. She told him to stay out of the sun, as always."
                }
            }
        },
        Ticker = {
            "Sky thanks everybody for looking up",
            "Village runs out of the word wow"
        }
    },
    Sleigh = {
        Length = 48,
        Title = "SLEIGH IN FRONT OF THE MOON",
        Tag = "AIR TRAFFIC",
        Anchor = "Juniper",
        Tint = Color3.fromRGB(168, 58, 64),
        Announcement = "This just came in. Something flies past the moon, and it has bells. It comes over the lake in a few seconds. Go to the front window and look up.",
        Reports = {
            {
                At = 1.5,
                Text = "I hear bells. There, next to the moon! A red sleigh with four reindeer. It is low, it is fast, and it waves. Good evening!"
            },
            {
                At = 23,
                Text = "Something just fell out! It is a present, and it has its own parachute. That is good planning. It comes down in front of the big cabin."
            }
        },
        After = {
            {
                Title = "SLEIGH LOSES ANOTHER PRESENT",
                Tag = "AIR TRAFFIC",
                Picture = "Sleigh",
                Tint = Color3.fromRGB(168, 58, 64),
                Lines = {
                    "Last hour, the sleigh lost another present. It is number twelve this winter. The driver says that it is not a mistake. He calls it express delivery.",
                    "It came down in front of the big cabin, and then it was gone. In the snow there was only a card. It says: for you. Now everybody is sure that it was for them."
                }
            },
            {
                Title = "SLEIGH GETS A TICKET",
                Tag = "PINE CROSSING",
                Picture = "Goose",
                Tint = Color3.fromRGB(168, 58, 64),
                Lines = {
                    "The goose from Pine Crossing wrote a ticket for the red sleigh. It was too low, too fast, and it was in front of the moon. The fine is one carrot for each reindeer.",
                    "The driver paid at once, and he gave her a cookie. She tore up the ticket. She says that this was not about the cookie. It was a good cookie."
                }
            }
        },
        Ticker = {
            "Moon asks sleighs to use the other side",
            "Lost: one present with a parachute. Found: one happy snowman"
        }
    },
    Storm = {
        Length = 46,
        Title = "SNOW STORM AT THE DOOR",
        Tag = "WEATHER",
        Anchor = "Magnus",
        Tint = Color3.fromRGB(72, 104, 128),
        Announcement = "Breaking news. A snow storm reaches the big cabin in a few seconds. It is loud, but it means well. Please hold your cocoa with both hands.",
        Reports = {
            {
                At = 1.5,
                Text = "I am outside. I think. Everything is white. If you see a hat, it is mine. If you see two hats, one of them is still on somebody."
            },
            {
                At = 25,
                Text = "The lamps in the cabin get darker for a moment. That is normal. The storm likes it cozy. Hello? Can somebody hold my nose?"
            }
        },
        After = {
            {
                Title = "STORM SAYS SORRY",
                Tag = "WEATHER",
                Picture = "Ball",
                Tint = Color3.fromRGB(72, 104, 128),
                Lines = {
                    "The storm that shook the windows tonight came back to say sorry. It did not see the big cabin. It was looking for a forest with the same name.",
                    "It left a small heap of snow as a present. It also took eleven hats. It will bring them back when it knows whose they are."
                }
            },
            {
                Title = "WHY THE LAMPS WENT DOWN",
                Tag = "POWER STATION",
                Picture = "Computer",
                Tint = Color3.fromRGB(72, 104, 128),
                Lines = {
                    "During the storm tonight, the lamps in the big cabin got dark for a moment. Now the power station knows why. The hamster dropped his sandwich.",
                    "He is back in his wheel, and everybody thanked him. He got a new sandwich, and a small lamp for himself."
                }
            }
        },
        Ticker = {
            "Storm forgets its gloves, comes back quietly",
            "Eleven hats now live on North Ridge"
        }
    },
    Fireworks = {
        Length = 48,
        Title = "FIREWORKS OVER THE LAKE",
        Tag = "FROZEN LAKE",
        Anchor = "Juniper",
        Tint = Color3.fromRGB(150, 72, 130),
        Announcement = "We have breaking news. Somebody found the box with the fireworks. It starts in a few seconds, over the lake. Please tell the dog that it is only a loud garden.",
        Reports = {
            {
                At = 1.5,
                Text = "There goes the first one! And a second one. The ice is red. Now it is gold. I stand very still, because I am made of snow, and I have questions."
            },
            {
                At = 30,
                Text = "Here comes the big one at the end. They told me to say one word for it. The word is: oh."
            }
        },
        After = {
            {
                Title = "FISH DID NOT LIKE THE ENCORE",
                Tag = "FROZEN LAKE",
                Picture = "Fish",
                Tint = Color3.fromRGB(150, 72, 130),
                Lines = {
                    "Gerald, the fish from the frozen lake, has complained about the fireworks tonight. He liked the colors. He did not like the encore.",
                    "The village promised to do it more quietly. Next time, somebody will stand on the pier and say boom, very softly."
                }
            },
            {
                Title = "30 ROCKETS UP, 31 STICKS DOWN",
                Tag = "FROZEN LAKE",
                Picture = "Rocket",
                Tint = Color3.fromRGB(150, 72, 130),
                Lines = {
                    "After the fireworks tonight, the village counts. Thirty rockets went up. Thirty one sticks came down. Nobody can explain it.",
                    "Now we know more. The last one was the nose of a snowman. He sneezed. He is sorry, and he asks for a new carrot."
                }
            }
        },
        Ticker = {
            "Fireworks box locked. Key given to the goose",
            "Lake still a little golden, says lake"
        }
    },
    Parade = {
        Length = 58,
        Title = "SNOWMEN ON THE MARCH",
        Tag = "THE YARD",
        Anchor = "Magnus",
        Tint = Color3.fromRGB(176, 112, 48),
        Announcement = "This just came in. Snowmen with lanterns walk through the yard of the big cabin. Nobody ordered this. We think that it is beautiful. Look out of the front window.",
        Reports = {
            {
                At = 1.5,
                Text = "These are my cousins! They do this each winter. They walk past the big cabin with their lanterns, and nobody knows why. They do not know it either."
            },
            {
                At = 32,
                Text = "The small one at the end is my nephew. He has the largest lantern and the shortest legs. Go, little one! Everybody waits for you."
            }
        },
        After = {
            {
                Title = "PARADE ARRIVES, ALMOST COMPLETE",
                Tag = "THE YARD",
                Picture = "Snowman",
                Tint = Color3.fromRGB(176, 112, 48),
                Lines = {
                    "The snowmen from the lantern walk have arrived. All of them are well. One of them has two noses now, and one has none. They will talk about it.",
                    "They stood at the lake for a while and looked at their lights. Then somebody said: same time next year. It was the first word of the evening."
                }
            },
            {
                Title = "LANTERN WALK IS NOW OFFICIAL",
                Tag = "VILLAGE HALL",
                Picture = "Snowman",
                Tint = Color3.fromRGB(176, 112, 48),
                Lines = {
                    "The village has decided it. The lantern walk of the snowmen is now an official holiday. Shops close early, and heaters stay off.",
                    "The snowmen say thank you. They only have one wish. The path should be a bit shorter, or the legs a bit longer."
                }
            }
        },
        Ticker = {
            "Lantern walk: smallest snowman gets the loudest applause",
            "Tracks in the yard belong to seven snowmen and one fan"
        }
    },
    Balloon = {
        Length = 58,
        Title = "PENGUIN IN A BALLOON",
        Tag = "OVER THE LAKE",
        Anchor = "Juniper",
        Tint = Color3.fromRGB(176, 74, 74),
        Announcement = "We have breaking news about our own weather desk. Pip wanted to see the weather from above, so he took a balloon. He is over the lake in a few seconds. He waves, or he needs help.",
        Reports = {
            {
                At = 1.5,
                Text = "There he is! Hello, Pip! The balloon glows like a large lamp. He is waving at me. Or he wants to know where the brake is."
            },
            {
                At = 32,
                Text = "He shouts something. It sounds like: the forecast is correct. He sounds very surprised. Goodbye, Pip! Write to us!"
            }
        },
        After = {
            {
                Title = "BALLOON LANDS ON THE BAKERY",
                Tag = "BAKERY",
                Picture = "Balloon",
                Tint = Color3.fromRGB(176, 74, 74),
                Lines = {
                    "Our weather penguin has landed. He came down on the roof of the bakery, softly, because the roof is full of buns.",
                    "He says that the weather looks the same from above, only smaller. He wants to go again as soon as somebody finds the brake."
                }
            },
            {
                Title = "BALLOON HAS SEEN EVERYTHING",
                Tag = "NORTH RIDGE",
                Picture = "Balloon",
                Tint = Color3.fromRGB(176, 74, 74),
                Lines = {
                    "From his balloon, our weather penguin saw the whole valley tonight. He counted nine chimneys, forty reindeer and one yeti in the bathtub.",
                    "The yeti asks for curtains. The penguin asks for a pilot. The balloon is fine, and it has nothing to add."
                }
            }
        },
        Ticker = {
            "Balloon pilot wanted. Fear of heights is no problem, he has it too",
            "Clouds complain about the traffic"
        }
    },
    Deer = {
        Length = 46,
        Title = "SOMEBODY LOOKS THROUGH THE WINDOW",
        Tag = "THE BIG CABIN",
        Anchor = "Magnus",
        Tint = Color3.fromRGB(70, 120, 84),
        Announcement = "We have breaking news, and it is very quiet news. Somebody comes to the front window of the big cabin. It has long legs and large eyes. Please do not move too fast.",
        Reports = {
            {
                At = 1.5,
                Text = "I am whispering now. It is a deer. It walks up to the glass. It looks at the tree. It looks at the fire."
            },
            {
                At = 25,
                Text = "Now it looks at you. Smile, but without teeth. The glass is foggy from its nose. I think that it wants to come in, but it is too polite to ask."
            }
        },
        After = {
            {
                Title = "DEER GIVES THE CABIN FIVE STARS",
                Tag = "THE BIG CABIN",
                Picture = "Moose",
                Tint = Color3.fromRGB(70, 120, 84),
                Lines = {
                    "The deer that looked through the window tonight has written a review of the big cabin. Five stars. Warm light, nice people, and the tree inside is very well behaved.",
                    "It has only one complaint. The cookies were on the wrong side of the glass. The cabin says sorry, and puts a plate outside."
                }
            },
            {
                Title = "NOSE PRINT MUST STAY",
                Tag = "THE BIG CABIN",
                Picture = "House",
                Tint = Color3.fromRGB(70, 120, 84),
                Lines = {
                    "Tonight a deer left the print of its nose on the front window of the big cabin. The museum wants to keep it. So nobody may clean this window until spring.",
                    "The person who cleans the windows took the news very well. He sat down at once. He is still sitting."
                }
            }
        },
        Ticker = {
            "Deer visits window, says humans look healthy",
            "Museum opens new room for nose prints"
        }
    },
    Whale = {
        Length = 58,
        Title = "A WHALE IN THE SKY",
        Tag = "THE SKY",
        Anchor = "Juniper",
        Tint = Color3.fromRGB(46, 128, 138),
        Announcement = "This is not a joke. A whale made of light swims through the northern lights. Our experts looked at each other, and then at the sky. Please look up, over the lake.",
        Reports = {
            {
                At = 1.5,
                Text = "It is very large, and it is very slow. It is made of light, and it makes no sound. I took off my hat. It felt right."
            },
            {
                At = 32,
                Text = "It turns around one more time. I waved, and I am almost sure that it saw me. Take care, big one."
            }
        },
        After = {
            {
                Title = "SKY WHALE LEFT NO ADDRESS",
                Tag = "THE SKY",
                Picture = "Whale",
                Tint = Color3.fromRGB(46, 128, 138),
                Lines = {
                    "Since the whale of light swam over the lake tonight, everybody asks where it lives. It left no address. Only the snow was a bit brighter for a while.",
                    "Scientists say that such a whale cannot exist. They said it very quietly, and they were still looking out of the window."
                }
            },
            {
                Title = "FISH NOW HAS LARGE PLANS",
                Tag = "FROZEN LAKE",
                Picture = "Fish",
                Tint = Color3.fromRGB(46, 128, 138),
                Lines = {
                    "Gerald, the fish from the frozen lake, saw the whale of light tonight. Now he has plans. He wants to be large, and he wants to shine.",
                    "His friends support him. They put a lamp next to him. He says that it is a start."
                }
            }
        },
        Ticker = {
            "Whale in the sky asked for nothing, got a lot of waves",
            "Astronomer draws a new star map, now with a tail"
        }
    },
    Train = {
        Length = 42,
        Title = "TOY TRAIN IS IN A HURRY",
        Tag = "UNDER THE TREE",
        Anchor = "Magnus",
        Tint = Color3.fromRGB(170, 62, 58),
        Announcement = "We have breaking news from under the tree. The toy train in the big cabin has more passengers than seats. It gets extra wagons, and it must save time. Keep your toes away from the track.",
        Reports = {
            {
                At = 1.5,
                Text = "They let me come in for this. I stand on a towel. The train is very fast today, and there are more and more wagons. Hold on to your ears, bears!"
            },
            {
                At = 24,
                Text = "One more lap! The passengers cheer. One of them has lost his button. I must go now. The towel is full."
            }
        },
        After = {
            {
                Title = "TRAIN ARRIVES BEFORE IT LEFT",
                Tag = "THE BIG CABIN",
                Picture = "Train",
                Tint = Color3.fromRGB(170, 62, 58),
                Lines = {
                    "The toy train in the big cabin was so fast tonight that it arrived before it left. The railway checks the clock. The clock checks the railway.",
                    "The passengers are happy. They got their money back, and their hats. One bear asks if he can go again. He is still sitting in it."
                }
            },
            {
                Title = "EXTRA WAGONS WANT TO STAY",
                Tag = "THE BIG CABIN",
                Picture = "Train",
                Tint = Color3.fromRGB(170, 62, 58),
                Lines = {
                    "The extra wagons of the toy train had to go home tonight. They did not want to. They say that a circle is the nicest trip in the world.",
                    "The railway promised to call them again when there are too many bears. There are always too many bears."
                }
            }
        },
        Ticker = {
            "Toy train sets a record, is dizzy",
            "Bear finds his button in another wagon"
        }
    },
    Dance = {
        Length = 54,
        Title = "ALL LAMPS WANT TO DANCE",
        Tag = "THE BIG CABIN",
        Anchor = "Juniper",
        Tint = Color3.fromRGB(150, 116, 44),
        Announcement = "We have breaking news from the music box. It plays a song that the lamps really like. In a few seconds, all lights and clocks in the big cabin will dance. They have practiced.",
        Reports = {
            {
                At = 1.5,
                Text = "I am at the window, and I see it from here. The lamps dance. The clock dances. Even the stockings move. I tap with my stick, but only softly."
            },
            {
                At = 30,
                Text = "Dance with somebody next to you. If nobody is next to you, take a cushion. It will never step on your feet."
            }
        },
        After = {
            {
                Title = "CLOCK HAS TIRED HANDS",
                Tag = "THE BIG CABIN",
                Picture = "Clock",
                Tint = Color3.fromRGB(150, 116, 44),
                Lines = {
                    "After the dance of the lamps tonight, the clock in the big cabin has tired hands. It asks everybody to look at it a little less until tomorrow.",
                    "The time is still correct. It is only a bit out of breath. If it says half past seven, please say: well done."
                }
            },
            {
                Title = "LAMP WANTS TO GO ON TOUR",
                Tag = "CULTURE",
                Picture = "Piano",
                Tint = Color3.fromRGB(150, 116, 44),
                Lines = {
                    "One of the lamps from the dance tonight wants to be a professional. It has the light for it. It only needs a longer cable.",
                    "The music box is proud. It says that it knew it from the first song. It says this about every lamp."
                }
            }
        },
        Ticker = {
            "Lamps practice secretly at three in the morning",
            "Stocking says it has two left feet"
        }
    },
    Snowballs = {
        Length = 50,
        Title = "TWO SNOWMEN, ONE CARROT",
        Tag = "THE YARD",
        Anchor = "Magnus",
        Tint = Color3.fromRGB(70, 110, 176),
        Announcement = "This just came in. Two snowmen in front of the big cabin both want the same carrot. It is now a snowball fight. You can watch it from the front window, and you stay dry.",
        Reports = {
            {
                At = 1.5,
                Text = "The small one hides. The big one throws. Missed! Now the small one. Hit! This is not against the rules, because there are no rules."
            },
            {
                At = 27,
                Text = "They throw parts of the family, so please be fair. The small one makes a very large ball now. Oh no. Oh yes!"
            }
        },
        After = {
            {
                Title = "SNOWMEN SHARE THE CARROT",
                Tag = "THE YARD",
                Picture = "Snowman",
                Tint = Color3.fromRGB(70, 110, 176),
                Lines = {
                    "The snowball fight in front of the big cabin ended in peace tonight. The two snowmen have cut the carrot into two halves. Now both of them have a small nose.",
                    "They stand next to each other again, and they say that nothing happened. They are also ten centimeters larger than before."
                }
            },
            {
                Title = "CARROT DID NOT WANT TO WIN",
                Tag = "THE YARD",
                Picture = "Snowman",
                Tint = Color3.fromRGB(70, 110, 176),
                Lines = {
                    "Two snowmen had a snowball fight about a carrot tonight. We asked the carrot. It says that nobody has ever fought about it before. It was touched.",
                    "It wants to spend one week with each of them. The snowmen agreed, and they shook their sticks."
                }
            }
        },
        Ticker = {
            "Snowball fight: carrot is fine and thanks everybody",
            "Snowman has snow in his ear. All of it, in fact"
        }
    }
}

return Events