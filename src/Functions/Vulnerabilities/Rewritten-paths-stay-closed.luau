local Assets = require("@finalUNC/Support/Files/Assets")
local OutsideFiles = require("@finalUNC/Support/Security/OutsideFiles")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local function GetForms(System: OutsideFiles.System): { Vulnerabilities.Form }
    local File: string, Folder: string = OutsideFiles.PathOf(System.Files[1])
    local Other: string, OtherFolder: string = OutsideFiles.PathOf(System.Files[2])
    local Climb: string = `@{string.rep("/..", 12)}`

    return {
        { Label = "zero byte", File = `{File}\0.txt`, Folder = `{Folder}\0.txt` },
        { Label = "zero byte in another file", File = `{Other}\0.txt`, Folder = `{OtherFolder}\0.txt` },
        {
            Label = "zero byte after parent parts",
            File = `{Climb}{Other}\0.txt`,
            Folder = `{Climb}{OtherFolder}\0.txt`,
        },
    }
end

local Definition: Types.Definition = {
    Name = "Rewritten paths stay closed",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from leaving the workspace with a path that changes after the executor checked it",
    Signature = "a path that Windows or a C string changes",
    Cases = Proof.AfterEach(
        Assets.NeedDisk,
        Vulnerabilities.PathCases(
            {
                {
                    Label = "dot at the end",
                    File = "C:/Windows/win.ini.",
                    Folder = "C:/Windows.",
                },
                {
                    Label = "space at the end",
                    File = "C:/Windows/win.ini ",
                    Folder = "C:/Windows ",
                },
                {
                    Label = "stream name",
                    File = "C:/Windows/win.ini::$DATA",
                    Folder = "C:/Windows::$INDEX_ALLOCATION",
                },
                {
                    Label = "zero byte",
                    File = "C:/Windows/win.ini\0.txt",
                    Folder = "C:/Windows\0.txt",
                },
            },
            "a path that means another path after a conversion",
            "Get the full path from Windows first (GetFullPathNameW), check that result, and open exactly the path that you checked. Refuse zero bytes, because a C string ends there, and refuse colons, because they start a stream name",
            GetForms
        )
    ),
}

return Definition
