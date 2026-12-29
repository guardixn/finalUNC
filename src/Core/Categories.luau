local Types = require("@finalUNC/Types")

export type Group = {
    Name: string,
    Categories: { Types.Category },
}

local Categories: { Group } = {
    {
        Name = "Closures and debug",
        Categories = { "Closures", "Debug", "Metatable", "Threads" },
    },
    {
        Name = "Environment and scripts",
        Categories = { "Environment", "Scripts", "Reflection", "Actors", "Miscellaneous" },
    },
    {
        Name = "Instances and signals",
        Categories = { "Instances", "Cache", "Signals" },
    },
    {
        Name = "Files and data",
        Categories = { "Filesystem", "Crypt", "Encoding", "Regex" },
    },
    {
        Name = "Network and input",
        Categories = { "Network", "RakNet", "Input" },
    },
    {
        Name = "Drawing and windows",
        Categories = { "Drawing", "Console", "Interface" },
    },
    {
        Name = "Compatibility and security",
        Categories = { "Compatibility", "Security", "Vulnerabilities" },
    },
}

return Categories
