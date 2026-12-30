local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local Definition: Types.Definition = {
    Name = "Web requests stay on the web",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Timeout = 40,
    Purpose = "Stops scripts from reading files of the PC with an unusual form of a file address",
    Signature = "file addresses that a simple text search misses",
    Cases = Vulnerabilities.AddressCases({
        {
            Label = "the short form of a file address",
            Folder = "file:/C:/Windows/",
            Level = "Core",
            Fix = 'Parse the address with the URL parser of your HTTP library and allow only the schemes http and https. A search for "file://" misses the short form, which is also valid. In libcurl, set CURLOPT_PROTOCOLS_STR to "http,https"',
        },
        {
            Label = "a file address after a space",
            Folder = " file:///C:/Windows/",
            Level = "Strict",
            Fix = "Remove spaces and control characters at both ends of the address before you check the scheme, and send exactly the text that you checked. Some HTTP libraries remove them after your check",
        },
    }),
}

return Definition
