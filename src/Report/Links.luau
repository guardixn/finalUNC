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
            Address = `{Repository}/Documentation/{Record.Category}/{File}.md`,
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
} :: { Link }

Links.LoadLine = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/sevenv1/finalUNC/main/finalUNC.luau"))()'

return Links
