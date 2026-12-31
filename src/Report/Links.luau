local Types = require("@finalUNC/Types")

export type Link = {
    Name: string,
    Address: string,
}

local Links = {}

local Repository: string = "https://github.com/sevenv1/finalUNC/blob/main"

function Links.Of(Record: Types.Record): { Link }
    if Record.Category == "Custom" then
        return {}
    end

    local File: string = string.gsub(string.gsub(Record.Name, "[^%w_%.%-]+", "-"), "%-+$", "")

    return {
        {
            Name = "Documentation",
            Address = `https://docs.finalunc.cloud/{File}`,
        },
        {
            Name = "Code of the checks",
            Address = `{Repository}/src/Functions/{Record.Category}/{File}.luau`,
        },
    }
end

Links.All = {
    {
        Name = "Discord",
        Address = "discord.gg/nvvkcE4dfQ",
    },
    {
        Name = "GitHub",
        Address = "github.com/sevenv1/finalUNC",
    },
    {
        Name = "Docs",
        Address = "docs.finalunc.cloud",
    },
} :: { Link }

Links.Lobby = {
    PlaceId = 91616850510630,
    Address = "https://www.roblox.com/games/91616850510630",
}

Links.LoadLine = 'loadstring(game:HttpGet("https://finalunc.cloud/script"))()'

return Links
