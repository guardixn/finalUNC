--!strict
local Types = require(script.Parent.Types)

local Cast: {[string]: Types.Person} = {
    Juniper = {Name = "JUNIPER FROST", Role = "Evening anchor", Voice = "2", Rate = 16},
    Magnus = {Name = "MAGNUS FLOE", Role = "Morning, noon and nap anchor", Voice = "3", Rate = 19},
    Pip = {Name = "PIP WADDLE", Role = "Weather, live from the fridge", Voice = "8", Rate = 16},
    Carl = {Name = "CARL DRIFT", Role = "Outdoor reporter, melts above 0", Voice = "7", Rate = 16.3},
    Seller = {Name = "ADVERT", Role = "", Voice = "11", Rate = 11.8},
    Hoot = {Name = "PROFESSOR HOOT", Role = "Knows things, sleeps in class", Voice = "1", Rate = 17},
    Byte = {Name = "BYTE", Role = "Explains things, is one", Voice = "9", Rate = 13.4, Speed = 1.25},
    Crumb = {Name = "CHEF CRUMB", Role = "Cook, careful around ovens", Voice = "5", Rate = 14.8, Pitch = 3},
    Dash = {Name = "ROLF DASH", Role = "Sports, talks faster than he runs", Voice = "5", Rate = 15.8},
    Nibble = {Name = "MILA NIBBLE", Role = "Lost and Found, counter three", Voice = "4", Rate = 17, Pitch = 2},
    Shell = {Name = "INSPECTOR SHELL", Role = "Always arrives, later", Voice = "1", Rate = 17, Pitch = -5},
    Thimble = {Name = "OLD THIMBLE", Role = "Elf, 412 years of advice", Voice = "3", Rate = 18, Pitch = -4},
    Yeti = {Name = "THE YETI", Role = "Lives on North Ridge, likes visitors", Voice = "7", Rate = 16.4, Pitch = -6},
    Goose = {Name = "THE GOOSE", Role = "Traffic officer, no mercy", Voice = "6", Rate = 17, Pitch = 2},
    Turbo = {Name = "TURBO", Role = "Fastest snail of the valley", Voice = "1", Rate = 16, Pitch = -2},
    Whiskerton = {Name = "MISTER WHISKERTON", Role = "Wants to be mayor", Voice = "1", Rate = 18.6, Pitch = 2},
    Hazel = {Name = "HAZEL ACORN", Role = "Bank director", Voice = "4", Rate = 18, Pitch = 4},
    Comet = {Name = "COMET JUNIOR", Role = "Pilot since Tuesday", Voice = "5", Rate = 14.8, Pitch = 4},
    Moose = {Name = "THE MOOSE", Role = "Reads slowly", Voice = "7", Rate = 16.8, Pitch = -4},
    Baker = {Name = "THE BAKERY ROBOT", Role = "Cannot stop", Voice = "10", Rate = 12.4, Speed = 1.25}
}

return Cast