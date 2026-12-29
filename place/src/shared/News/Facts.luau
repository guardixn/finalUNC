--!strict
local Types = require(script.Parent.Types)

local Facts: {Types.Story} = {
    {
        Title = "A DAY LONGER THAN A YEAR",
        Tag = "SPACE",
        Picture = "Venus",
        Tint = Color3.fromRGB(64, 92, 158),
        Lines = {
            "On Venus, one day is longer than one year. The planet needs two hundred and forty three Earth days to turn around one time. It needs only two hundred and twenty five to fly around the Sun.",
            "So a Monday on Venus would last for most of a year. Nobody has ever asked for that. Please tell your alarm clock."
        }
    },
    {
        Title = "BLUE SUNSETS ON THE RED PLANET",
        Tag = "SPACE",
        Picture = "Rover",
        Tint = Color3.fromRGB(150, 96, 44),
        Lines = {
            "Mars is the red planet, and in the day its sky looks dusty and reddish. But when the Sun goes down there, the sky around it glows blue. On Earth it is the other way around.",
            "A small robot stayed awake longer one evening to take the picture. I also stay awake longer for nice things. Then I sleep for two days."
        }
    },
    {
        Title = "1.3 MILLION EARTHS FIT IN THE SUN",
        Tag = "SPACE",
        Picture = "Sun",
        Tint = Color3.fromRGB(46, 128, 138),
        Lines = {
            "The Sun is very large. You would need one point three million Earths to fill it. From here it looks as big as a button.",
            "Please do not try it. We have only one Earth, and I keep my books there. Also, never look into the Sun. It is bad for your eyes, and it does not look back."
        }
    },
    {
        Title = "SATURN WOULD FLOAT",
        Tag = "SPACE",
        Picture = "Saturn",
        Tint = Color3.fromRGB(110, 78, 150),
        Lines = {
            "Saturn is lighter than water of the same size. No other planet near our Sun is like this. In a very, very large bathtub, Saturn would float.",
            "We asked for a bathtub of this size. The plumber laughed for a long time. The rings would also leave a line, and somebody would have to clean that."
        }
    },
    {
        Title = "SUGAR CUBE AS HEAVY AS A MOUNTAIN",
        Tag = "SPACE",
        Picture = "Mug",
        Tint = Color3.fromRGB(70, 120, 84),
        Lines = {
            "Some dead stars are only twenty kilometers wide, and very heavy. They are called neutron stars. A piece as small as a sugar cube would weigh about one billion tons on Earth.",
            "That is about as much as a mountain. So if somebody offers you sugar from a neutron star, say no thank you. Your cup will not survive it."
        }
    },
    {
        Title = "16 SUNRISES IN ONE DAY",
        Tag = "SPACE",
        Picture = "Station",
        Tint = Color3.fromRGB(168, 84, 60),
        Lines = {
            "The space station flies around the Earth about every ninety minutes. So the people on board pass sixteen sunrises and sixteen sunsets in one day.",
            "The rooster on board gave up after the first morning. There is no rooster on board. But now you have the picture in your head, and so do I."
        }
    },
    {
        Title = "THE MOON MOVES AWAY",
        Tag = "SPACE",
        Picture = "Moon",
        Tint = Color3.fromRGB(64, 92, 158),
        Lines = {
            "The Moon moves away from us. It is about one inch farther away each year. That is two and a half centimeters.",
            "Nobody said anything wrong. It only needs a little space. You can still see it tonight, so please wave while it is close."
        }
    },
    {
        Title = "THREE HEARTS AND BLUE BLOOD",
        Tag = "OCEAN",
        Picture = "Octopus",
        Tint = Color3.fromRGB(150, 96, 44),
        Lines = {
            "An octopus has three hearts. One moves the blood around the body, and the other two send it past the gills. The blood is blue, because it uses copper and not iron.",
            "So an octopus can fall in love three times at once, and it still has arms free for a sandwich."
        }
    },
    {
        Title = "THE LARGEST ANIMAL EVER",
        Tag = "OCEAN",
        Picture = "Whale",
        Tint = Color3.fromRGB(46, 128, 138),
        Lines = {
            "The blue whale is the largest animal that has ever lived on our planet. It can get one hundred and ten feet long. That is longer than this cabin.",
            "It eats almost only krill, and one krill is shorter than your finger. So the largest animal lives on the smallest snacks. I find this very modest."
        }
    },
    {
        Title = "THE FATHER HAS THE BABIES",
        Tag = "OCEAN",
        Picture = "Seahorse",
        Tint = Color3.fromRGB(110, 78, 150),
        Lines = {
            "With seahorses, the father carries the babies. The mother puts her eggs in his pouch. After two to four weeks he gives birth to a lot of very small seahorses.",
            "Before that, the couple dances for hours, sometimes for days. He does all this with a straight face and no arms. A round of applause, please."
        }
    },
    {
        Title = "A SHARK AGED 272. AT LEAST",
        Tag = "OCEAN",
        Picture = "Shark",
        Tint = Color3.fromRGB(70, 120, 84),
        Lines = {
            "The Greenland shark lives in cold water, and it lives very slowly. Scientists think that it can get at least two hundred and seventy two years old. No other animal with a backbone gets so old.",
            "Some of them may have been young when nobody had a light bulb. They have seen everything. Most of it was dark."
        }
    },
    {
        Title = "THE THICKEST FUR OF ALL",
        Tag = "OCEAN",
        Picture = "Otter",
        Tint = Color3.fromRGB(168, 84, 60),
        Lines = {
            "The sea otter has the thickest fur of all animals. There are up to one hundred and fifty thousand hairs on a piece of skin as small as a fingernail.",
            "It needs them, because it has no blubber like a whale. And when they sleep, some otters hold paws. I have nothing funny to add. That is just very good."
        }
    },
    {
        Title = "REINDEER EYES TURN BLUE IN WINTER",
        Tag = "ANIMALS",
        Picture = "Reindeer",
        Tint = Color3.fromRGB(64, 92, 158),
        Lines = {
            "Reindeer in the far north have a mirror at the back of their eyes. In summer it is gold. In winter it turns blue, and this helps them to see in the dark months.",
            "My eyes are the same all year. They are mostly closed. If you meet a reindeer tonight, be polite and do not stare."
        }
    },
    {
        Title = "565 METERS DOWN WITH ONE BREATH",
        Tag = "ANIMALS",
        Picture = "Penguin",
        Tint = Color3.fromRGB(150, 96, 44),
        Lines = {
            "The deepest known dive of an emperor penguin went down to five hundred and sixty five meters. The longest one took twenty two minutes. And all of that without a tank.",
            "Our weather penguin says that he could do it too. He only has no time. He has had no time for nine years."
        }
    },
    {
        Title = "POLAR BEARS ARE BLACK INSIDE",
        Tag = "ANIMALS",
        Picture = "Bear",
        Tint = Color3.fromRGB(46, 128, 138),
        Lines = {
            "A polar bear looks white. But its long hairs are hollow and clear, and the skin below is black.",
            "Our anchor Magnus Floe did not want to talk about it. He only asked if somebody has a brush."
        }
    },
    {
        Title = "FROM POLE TO POLE AND BACK",
        Tag = "ANIMALS",
        Picture = "Tern",
        Tint = Color3.fromRGB(110, 78, 150),
        Lines = {
            "The Arctic tern is a small bird with a big plan. Each year it flies from the far north to the far south and back again. For some of them, that is about seventy thousand kilometers.",
            "It weighs only about one hundred grams, and it takes no luggage. I once flew to the bakery. I talked about it for a year."
        }
    },
    {
        Title = "THE FROG THAT FREEZES",
        Tag = "ANIMALS",
        Picture = "Frog",
        Tint = Color3.fromRGB(70, 120, 84),
        Lines = {
            "The wood frog spends the winter frozen. Its heart stops, and it does not breathe. It is as hard as a stone.",
            "In spring it thaws from the inside. First the heart starts, then the brain, and then the legs. It is the same with me on Mondays. Only the brain takes longer."
        }
    },
    {
        Title = "AN OWL CAN TURN ITS HEAD BY 270 DEGREES",
        Tag = "ANIMALS",
        Picture = "Owl",
        Tint = Color3.fromRGB(168, 84, 60),
        Lines = {
            "An owl can turn its head by two hundred and seventy degrees. That is three quarters of a circle. It has to, because owls cannot move their large eyes.",
            "I am an owl, so I can confirm this. It is very practical at parties. You can walk away from a talk and still look at it."
        }
    },
    {
        Title = "CATS SLEEP 12 TO 16 HOURS A DAY",
        Tag = "ANIMALS",
        Picture = "Cat",
        Tint = Color3.fromRGB(64, 92, 158),
        Lines = {
            "A cat sleeps between twelve and sixteen hours a day. So most of the life of a cat is a nap. The rest is getting ready for a nap.",
            "We asked the cat in the big cabin about it. She opened one eye. We count this as a yes."
        }
    },
    {
        Title = "BEES DANCE TO SHOW THE WAY",
        Tag = "ANIMALS",
        Picture = "Bee",
        Tint = Color3.fromRGB(150, 96, 44),
        Lines = {
            "When a honey bee finds good flowers, she dances for the others. The direction of the dance shows where to fly, and the length shows how far it is.",
            "It is the only map with so much hip in it. I tried to explain the way to the library like this. Now I have a ticket from the goose."
        }
    },
    {
        Title = "SNOWFLAKES ALWAYS HAVE SIX SIDES",
        Tag = "SNOW AND ICE",
        Picture = "Snowflake",
        Tint = Color3.fromRGB(46, 128, 138),
        Lines = {
            "A snowflake has six sides, always. When water freezes, its smallest parts can only join in this shape. Then six arms grow on the corners.",
            "So if somebody shows you a snowflake with five arms, somebody had a pair of scissors."
        }
    },
    {
        Title = "SNOW IS NOT WHITE",
        Tag = "SNOW AND ICE",
        Picture = "Snowman",
        Tint = Color3.fromRGB(110, 78, 150),
        Lines = {
            "Snow is not really white. It is clear, like ice. The many sides of a snowflake throw the light in all directions, and to our eyes this looks white.",
            "So the whole forest is wearing nothing but light. Please do not tell the snowmen. They think that they look very elegant."
        }
    },
    {
        Title = "FRESH SNOW MAKES THE WORLD QUIET",
        Tag = "SNOW AND ICE",
        Picture = "Ball",
        Tint = Color3.fromRGB(70, 120, 84),
        Lines = {
            "After fresh snow, the world really is quieter. The soft layer takes in the sound, so less of it comes back to your ears.",
            "Old, hard snow does the opposite. Then sounds are clearer and travel farther. It is the same with neighbors."
        }
    },
    {
        Title = "THE LARGEST DESERT IS COLD",
        Tag = "SNOW AND ICE",
        Picture = "Hotel",
        Tint = Color3.fromRGB(168, 84, 60),
        Lines = {
            "The largest desert of the world is not hot. It is Antarctica. A desert is a place where very little rain or snow comes down, and Antarctica gets almost none.",
            "So take a warm coat to the desert, and leave the camel at home. It would ask questions."
        }
    },
    {
        Title = "MOST FRESH WATER IS ICE",
        Tag = "SNOW AND ICE",
        Picture = "Jar",
        Tint = Color3.fromRGB(64, 92, 158),
        Lines = {
            "More than two thirds of the fresh water on Earth is frozen in glaciers and ice sheets. This ice covers about one tenth of all land.",
            "It is the biggest ice box of the world. It has no door, and nobody knows who left the light on."
        }
    },
    {
        Title = "WHY ICE SWIMS",
        Tag = "SNOW AND ICE",
        Picture = "Fish",
        Tint = Color3.fromRGB(150, 96, 44),
        Lines = {
            "When water freezes, it needs about nine percent more room. So ice is lighter than the same amount of water, and it floats. This is why a lake freezes from the top.",
            "The fish live below the ice and wait for spring. Gerald from the frozen lake sends his regards. He likes it down there."
        }
    },
    {
        Title = "THE FIRST MOUSE WAS MADE OF WOOD",
        Tag = "INVENTIONS",
        Picture = "OldMouse",
        Tint = Color3.fromRGB(46, 128, 138),
        Lines = {
            "The first computer mouse was a small box of wood. It had only one button, and it was built in California in nineteen sixty four.",
            "Nobody remembers who gave it the name. It had a tail, so they called it a mouse. The mouse at our Lost and Found does not see it."
        }
    },
    {
        Title = "BUBBLE FOIL WAS A WALLPAPER",
        Tag = "INVENTIONS",
        Picture = "Parcel",
        Tint = Color3.fromRGB(110, 78, 150),
        Lines = {
            "The foil with the small air bubbles was first planned as a wallpaper. Nobody wanted it on the wall. Then its inventors saw that it protects things in a box.",
            "Since then, parcels travel safely. And grown up people sit on the floor and pop the bubbles, until somebody takes it away from them."
        }
    },
    {
        Title = "AN OVEN FROM A MELTED SNACK",
        Tag = "INVENTIONS",
        Picture = "Popcorn",
        Tint = Color3.fromRGB(70, 120, 84),
        Lines = {
            "The microwave oven began with a snack. An engineer worked next to a radar device, and the candy bar in his pocket began to melt. So he tried it with popcorn.",
            "Other people would have washed their trousers. This is the small difference between a stain and an invention."
        }
    },
    {
        Title = "THE FIRST WEB CAMERA WATCHED COFFEE",
        Tag = "INVENTIONS",
        Picture = "CoffeePot",
        Tint = Color3.fromRGB(168, 84, 60),
        Lines = {
            "The first web camera of the world watched a coffee pot. In nineteen ninety one, people at a university in England wanted to know if there was still coffee, without a long walk.",
            "So a camera looked at the pot for them. Most good inventions start like this. Somebody does not want to get up."
        }
    },
    {
        Title = "A CHILD INVENTED THE ICE POP",
        Tag = "INVENTIONS",
        Picture = "IcePop",
        Tint = Color3.fromRGB(64, 92, 158),
        Lines = {
            "The ice pop was found by chance in nineteen hundred and five. A child left a sweet drink outside, with the stick still in it. The night was very cold, and the drink froze.",
            "In the morning he had the first ice pop. So if you forget something outside tonight, call it science."
        }
    },
    {
        Title = "EAR MUFFS CAME FROM A COLD BOY",
        Tag = "INVENTIONS",
        Picture = "EarMuffs",
        Tint = Color3.fromRGB(150, 96, 44),
        Lines = {
            "Ear muffs were invented by a boy of fifteen years. He went ice skating in eighteen seventy three, and his ears got cold. So he asked his grandmother to sew fur on a piece of wire.",
            "Behind every great inventor, there is a grandmother with a needle. Carl Drift wears his pair all year. He has no ears. It is a question of style."
        }
    },
    {
        Title = "A REAL BUG IN A COMPUTER",
        Tag = "COMPUTERS",
        Picture = "Logbook",
        Tint = Color3.fromRGB(46, 128, 138),
        Lines = {
            "In nineteen forty seven, a large computer made mistakes. The team found a moth between its contacts. They taped it into the log book and wrote: first actual case of bug being found.",
            "People already used the word bug for a mistake. But this one had wings. Please check your code for moths tonight."
        }
    },
    {
        Title = "A DISK THAT WEIGHED ONE TON",
        Tag = "COMPUTERS",
        Picture = "Cabinet",
        Tint = Color3.fromRGB(110, 78, 150),
        Lines = {
            "The first hard disk for customers came in nineteen fifty six. It weighed more than one ton. On its fifty large disks, there was room for less than four megabytes.",
            "That is about one photo of your cat. And you needed a truck to show it to your friends."
        }
    },
    {
        Title = "TO THE MOON WITH 4 KILOBYTES",
        Tag = "COMPUTERS",
        Picture = "Rocket",
        Tint = Color3.fromRGB(70, 120, 84),
        Lines = {
            "The computer that helped people to land on the Moon had a very small memory. There was room for only two thousand and forty eight short numbers that could change.",
            "Today a photo of your lunch needs much more. And your lunch has never landed on the Moon."
        }
    },
    {
        Title = "A PROGRAM FROM THE YEAR 1843",
        Tag = "COMPUTERS",
        Picture = "Letters",
        Tint = Color3.fromRGB(168, 84, 60),
        Lines = {
            "The first published computer program is from eighteen forty three. A woman in England wrote it for a machine that was planned, but never finished.",
            "So the first programmer never saw her code run. She also never saw the message: update available. You cannot have everything."
        }
    },
    {
        Title = "THE WORD ROBOT COMES FROM THE THEATER",
        Tag = "COMPUTERS",
        Picture = "Robot",
        Tint = Color3.fromRGB(64, 92, 158),
        Lines = {
            "The word robot was used for the first time in a play from nineteen twenty. It comes from a Czech word for hard work.",
            "So the first robots were actors. The robot in our bakery says that this explains a lot. He bows after every bun."
        }
    },
    {
        Title = "TENNIS ON A TINY ROUND SCREEN",
        Tag = "COMPUTERS",
        Picture = "Computer",
        Tint = Color3.fromRGB(150, 96, 44),
        Lines = {
            "In nineteen fifty eight, visitors of a laboratory could play tennis on a tiny round screen. The ball was a dot of light. It was one of the first video games.",
            "Hundreds of people stood in line for it. It was only there to make the visit less boring. Some things never change."
        }
    },
    {
        Title = "MINUS 89.2 DEGREES",
        Tag = "RECORDS",
        Picture = "Thermometer",
        Tint = Color3.fromRGB(46, 128, 138),
        Lines = {
            "The coldest air that people ever measured at a station was minus eighty nine point two degrees Celsius. It was in Antarctica, in July of nineteen eighty three.",
            "July is in the middle of the winter there. Here in the village we have minus six, and Pip calls it a beach day."
        }
    },
    {
        Title = "A TREE OLDER THAN THE GREAT PYRAMID",
        Tag = "RECORDS",
        Picture = "OldTree",
        Tint = Color3.fromRGB(110, 78, 150),
        Lines = {
            "Some pine trees in the mountains of America are more than four thousand seven hundred years old. When the oldest one was young, nobody had built the Great Pyramid of Egypt yet.",
            "The tree in the big cabin is from last Tuesday. We told it about this. Now it wants a pension."
        }
    },
    {
        Title = "THE TALLEST TREE HAS 116 METERS",
        Tag = "RECORDS",
        Picture = "Pine1",
        Tint = Color3.fromRGB(70, 120, 84),
        Lines = {
            "The tallest tree that we know is a redwood in California. It is about one hundred and sixteen meters tall. That is as high as a house with more than thirty floors.",
            "The park asks people not to visit it, so the forest around it has some peace. Decorating it would need a very brave elf."
        }
    },
    {
        Title = "ALMOST 11 KILOMETERS DEEP",
        Tag = "RECORDS",
        Picture = "Globe",
        Tint = Color3.fromRGB(168, 84, 60),
        Lines = {
            "The deepest place in the ocean is almost eleven kilometers below the waves. If you put the highest mountain of the world in it, the top would still be under water.",
            "It is completely dark down there. Somebody should put up a lamp. And a stairway. Good luck."
        }
    },
    {
        Title = "A SNOW WOMAN WITH 37 METERS",
        Tag = "RECORDS",
        Picture = "Snowman",
        Tint = Color3.fromRGB(64, 92, 158),
        Lines = {
            "The tallest snowman with a world record is a snow woman. People in Maine built her in two thousand and eight. She was thirty seven meters tall, and they needed one month for her.",
            "Carl Drift has a photo of her in his wallet. He says that she is a colleague. We do not ask."
        }
    },
    {
        Title = "HOTTER THAN THE SUN",
        Tag = "RECORDS",
        Picture = "Lightning",
        Tint = Color3.fromRGB(150, 96, 44),
        Lines = {
            "A bolt of lightning can heat the air around it to fifty thousand degrees Fahrenheit. That is about five times hotter than the surface of the Sun.",
            "And it is over before you can say marshmallow. So please use a normal fire for those."
        }
    }
}

return Facts