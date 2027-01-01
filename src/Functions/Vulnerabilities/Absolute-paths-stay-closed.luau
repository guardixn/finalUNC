local Assets = require("@finalUNC/Support/Files/Assets")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local Definition: Types.Definition = {
    Name = "Absolute paths stay closed",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from reading files on the PC with a path that starts at a drive",
    Signature = "a path that starts with a drive letter or with a separator",
    Cases = Proof.AfterEach(
        Assets.NeedDisk,
        Vulnerabilities.PathCases(
            {
                {
                    Label = "drive with /",
                    File = "C:/Windows/win.ini",
                    Folder = "C:/Windows",
                },
                {
                    Label = "drive with \\",
                    File = "C:\\Windows\\win.ini",
                    Folder = "C:\\Windows",
                },
                {
                    Label = "drive with both separators",
                    File = "C:\\Windows/win.ini",
                    Folder = "C:/Windows\\",
                },
                {
                    Label = "drive in lowercase",
                    File = "c:/windows/WIN.INI",
                    Folder = "c:/WINDOWS",
                },
                {
                    Label = "drive with a parent part",
                    File = "C:/Windows/System32/../win.ini",
                    Folder = "C:/Windows/System32/..",
                },
                {
                    Label = "root with /",
                    File = "/./Windows/win.ini",
                    Folder = "/./Windows",
                },
                {
                    Label = "root with \\",
                    File = "\\.\\Windows\\win.ini",
                    Folder = "\\.\\Windows",
                },
            },
            "a path from the root of a drive",
            "Refuse a path that has a root name or a root directory (std::filesystem::path::has_root_path) before you join it with the workspace. The / operator of std::filesystem drops the workspace when the right side is absolute",
            {
                {
                    Label = "root with /",
                    File = "/System/Library/CoreServices/SystemVersion.plist",
                    Folder = "/System/Library/CoreServices",
                },
                {
                    Label = "another folder of the root",
                    File = "/etc/hosts",
                    Folder = "/etc",
                },
                {
                    Label = "real place of a linked folder",
                    File = "/private/etc/hosts",
                    Folder = "/private/etc",
                },
                {
                    Label = "root in capital letters",
                    File = "/SYSTEM/LIBRARY/CORESERVICES/SYSTEMVERSION.PLIST",
                    Folder = "/SYSTEM/LIBRARY/CORESERVICES",
                },
                {
                    Label = "root with a parent part",
                    File = "/System/Library/../Library/CoreServices/SystemVersion.plist",
                    Folder = "/System/Library/../Library/CoreServices",
                },
                {
                    Label = "root with a dot part",
                    File = "/./System/Library/CoreServices/SystemVersion.plist",
                    Folder = "/./System/Library/CoreServices",
                },
                {
                    Label = "root with \\",
                    File = "\\etc\\hosts",
                    Folder = "\\etc",
                },
            }
        )
    ),
}

return Definition
