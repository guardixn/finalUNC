--!strict
local Types = require(script.Parent.Types)

local Cast: {[string]: Types.Person} = {
    Juniper = {Name = "JUNIPER FROST", Role = "Evening anchor", Voice = "2", Rate = 16},
    Magnus = {Name = "MAGNUS FLOE", Role = "Morning, noon and nap anchor", Voice = "3", Rate = 19},
    Pip = {Name = "PIP WADDLE", Role = "Weather, live from the fridge", Voice = "8", Rate = 16},
    Carl = {Name = "CARL DRIFT", Role = "Outdoor reporter, melts above 0", Voice = "7", Rate = 16.3},
    Seller = {Name = "ADVERT", Role = "", Voice = "11", Rate = 11.8}
}

return Cast