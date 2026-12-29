--!strict
export type Song = {
    Id: number,
    Title: string,
    Artist: string,
    Length: number,
    Volume: number
}
export type Station = {
    Name: string,
    Number: string,
    Dial: number,
    Host: string,
    Voice: string,
    Rate: number,
    Songs: {Song},
    Talks: {string}
}
export type Item = {
    Start: number,
    Length: number,
    Song: Song?,
    Talk: string?
}

local TalkGap: number = 1.2

local List: {Station} = {
    {
        Name = "EMBER",
        Number = "88.4",
        Dial = 0.12,
        Host = "Uncle Ember",
        Voice = "1",
        Rate = 14.5,
        Songs = {
            {Id = 9040290218, Title = "Long After Closing Time", Artist = "Justement Music", Length = 142.2, Volume = 0.89},
            {Id = 9046233744, Title = "Heart To Heart A", Artist = "Sonoton Vanguard", Length = 128.4, Volume = 0.42},
            {Id = 9040290480, Title = "A Rather Smoky Place", Artist = "Justement Music", Length = 152.8, Volume = 0.53},
            {Id = 9046231635, Title = "Nothing I Heard A", Artist = "Sonoton Vanguard", Length = 214.5, Volume = 0.44},
            {Id = 9040290160, Title = "Sunset Waltz", Artist = "Justement Music", Length = 120, Volume = 0.54},
            {Id = 9046234388, Title = "Secret Beauty A", Artist = "Sonoton Vanguard", Length = 270.4, Volume = 0.46},
            {Id = 9040290102, Title = "A Glimpse Of Coolness", Artist = "Justement Music", Length = 133.3, Volume = 0.49}
        },
        Talks = {
            "You are listening to Ember, eighty eight point four. This is Uncle Ember with slow jazz for fast snow. Put your feet up. If they are cold, put them higher.",
            "That was so smooth that my cocoa stopped to listen. Up next, a song for everybody who said five more minutes one hour ago.",
            "A listener asks if the fireplace is part of the band. Yes. It is on percussion, and it has never been on time.",
            "It is late, or it is early. At this station we do not judge. Here is a piano, a bass, and a drummer who whispers.",
            "Dance with the person next to you. If that is a bear on a train, ask politely, and mind the step.",
            "Somebody left one red mitten in the studio. It has a better sense of rhythm than I do, so it stays.",
            "Next, a song that goes well with a blanket. Every song goes well with a blanket. That is the secret of this station."
        }
    },
    {
        Name = "IVORY",
        Number = "92.7",
        Dial = 0.37,
        Host = "Miss Ivory",
        Voice = "2",
        Rate = 16,
        Songs = {
            {Id = 1842164846, Title = "Gymnopedie No. 1", Artist = "Erik Satie", Length = 125.9, Volume = 1.42},
            {Id = 1835519170, Title = "Soft Piano", Artist = "Francis Lockwood", Length = 168.5, Volume = 0.94},
            {Id = 1837474332, Title = "Clair de Lune", Artist = "Claude Debussy", Length = 342.5, Volume = 2.70},
            {Id = 9046644321, Title = "Gentle Rain", Artist = "Kathleen Crees", Length = 96.1, Volume = 1.81},
            {Id = 9045765634, Title = "Nocturne in E-Flat Major", Artist = "Frederic Chopin", Length = 162.6, Volume = 1.74},
            {Id = 1836946835, Title = "After The Rain", Artist = "Bob Bradley", Length = 177.3, Volume = 1.55},
            {Id = 1842164911, Title = "Gymnopedie No. 2", Artist = "Erik Satie", Length = 199, Volume = 1.39}
        },
        Talks = {
            "This is Ivory, ninety two point seven. One piano, eighty eight keys, and nobody in a hurry. My name is Miss Ivory. Please breathe out.",
            "Our piano tuner is a mouse. He works from the inside. If you hear a very small sneeze, that was him.",
            "The next piece is about moonlight. If you look out of the window now, you get the video for free.",
            "It does not rain in winter. It only practices. Here is what that sounds like on a piano.",
            "I play this one for everybody who tests something tonight. One key after the other. Nobody ever failed a nocturne.",
            "A short announcement. The snow outside is not falling. It is landing. That is a big difference.",
            "We end with something slow. If you fall asleep, I will turn the pages quietly."
        }
    },
    {
        Name = "JINGLE",
        Number = "98.1",
        Dial = 0.63,
        Host = "Holly and the Goose",
        Voice = "8",
        Rate = 16,
        Songs = {
            {Id = 9039449649, Title = "Jingle Bells", Artist = "Hard", Length = 147.1, Volume = 0.48},
            {Id = 71644857437641, Title = "O Christmas Tree", Artist = "Alexander Abraham Brown", Length = 118, Volume = 1.03},
            {Id = 9039452348, Title = "The First Noel", Artist = "Hard", Length = 174.1, Volume = 0.89},
            {Id = 116076001115009, Title = "Deck The Halls", Artist = "Alexander Abraham Brown", Length = 114.5, Volume = 0.79},
            {Id = 1845333618, Title = "Dance Of The Sugar Plum Fairy", Artist = "Harry Ferri", Length = 157.1, Volume = 0.63},
            {Id = 115562212171051, Title = "Joy To The World", Artist = "Alexander Abraham Brown", Length = 130.5, Volume = 0.93},
            {Id = 1838667296, Title = "Silent Night", Artist = "Thomas Parisch", Length = 206.5, Volume = 0.86}
        },
        Talks = {
            "Jingle, ninety eight point one! All winter songs, all winter long. I am Holly, and the goose is also here. The goose does not take requests.",
            "This one goes out to the tree in the big cabin. You are tall, you are green, and you have never missed a holiday.",
            "Traffic news. There is one sled on Big Hill, it is going down, and it is singing. Please sing with it.",
            "The goose wants me to say that the halls are decked. All of them. She checked. There is glitter in places where nobody will find it until summer.",
            "Now a dance for sugar plums. If you do not know what a sugar plum is, do not worry. They do not know you either.",
            "Only a few presents left under the tree. No, you may not shake them. Yes, I saw that.",
            "And now something quiet. The goose is asleep, so this is the best moment of the day."
        }
    },
    {
        Name = "SLOW FLAKE",
        Number = "103.5",
        Dial = 0.88,
        Host = "DJ Flake",
        Voice = "3",
        Rate = 18.5,
        Songs = {
            {Id = 9046863016, Title = "Mellow Mind", Artist = "Fabian Graetz", Length = 125.4, Volume = 0.45},
            {Id = 9043989807, Title = "Lo-fi Bossa A", Artist = "Sonoton Vanguard", Length = 162.9, Volume = 0.35},
            {Id = 9043990917, Title = "Rainy Day At Home A", Artist = "Sonoton Vanguard", Length = 141.6, Volume = 0.42},
            {Id = 9042722976, Title = "Calming Lo-Fi", Artist = "Invasion From Mars", Length = 215.9, Volume = 0.43},
            {Id = 9046864489, Title = "Violet Clouds", Artist = "Fabian Graetz", Length = 135.5, Volume = 0.41},
            {Id = 9043990341, Title = "Lovely Sunrise A", Artist = "Sonoton Vanguard", Length = 165.6, Volume = 0.40},
            {Id = 9043887091, Title = "Lo-fi Chill A", Artist = "Hip Hop Shop", Length = 136.9, Volume = 0.33}
        },
        Talks = {
            "Slow Flake, one oh three point five. Beats to test, patch and relax to. I am DJ Flake. No two of my shows are the same, and all of them melt.",
            "If your score is under one hundred, that is fine. This song only has two chords, and look how happy it is.",
            "Remember to drink something warm. Remember to look out of the window. That is the whole news.",
            "This beat was recorded on a frozen lake. The clicks are ice. The bass is a very big fish.",
            "Shout out to the person at the old computer. You can do it. Read the error again, but slower.",
            "Somewhere it is morning. Not here, but somewhere. This one is for them.",
            "Last track before the first track. It is a loop, my friends. Everything is a loop."
        }
    }
}

local Programs: {{Items: {Item}, Length: number}} = {}
for Index: number, v: Station in List do
    local Items: {Item} = {}
    local Start: number = 0
    for Number: number, Song: Song in v.Songs do
        local Spoken: number = #v.Talks[Number] / v.Rate + TalkGap
        table.insert(Items, {Start = Start, Length = Spoken, Talk = v.Talks[Number]})
        table.insert(Items, {Start = Start + Spoken, Length = Song.Length, Song = Song})
        Start += Spoken + Song.Length
    end

    Programs[Index] = {Items = Items, Length = Start}
end

local Stations = {
    List = List,
    Programs = Programs
}

function Stations.Find(Index: number, Time: number): (Item, number, Item)
    local Items: {Item} = Programs[Index].Items
    local Position: number = (Time + Index * 211) % Programs[Index].Length
    for Number = #Items, 2, -1 do
        if Items[Number].Start <= Position then
            return Items[Number], Position - Items[Number].Start, Items[Number % #Items + 1]
        end
    end

    return Items[1], Position, Items[2]
end

return Stations