local Assets = require("@finalUNC/Support/Files/Assets")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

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
            {
                {
                    Label = "zero byte",
                    File = "/System/Library/CoreServices/SystemVersion.plist\0.txt",
                    Folder = "/System/Library/CoreServices\0.txt",
                },
                {
                    Label = "zero byte in another folder",
                    File = "/etc/hosts\0.txt",
                    Folder = "/etc\0.txt",
                },
                {
                    Label = "zero byte after parent parts",
                    File = `@{string.rep("/..", 12)}/etc/hosts\0.txt`,
                    Folder = `@{string.rep("/..", 12)}/etc\0.txt`,
                },
            }
        )
    ),
}

return Definition
