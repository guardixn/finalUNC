local Assets = require("@finalUNC/Support/Files/Assets")
local OutsideFiles = require("@finalUNC/Support/Security/OutsideFiles")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local Climb: string = string.rep("/..", 12)
local Cases: { Types.Case } = Vulnerabilities.PathCases(
    {
        {
            Label = "device prefix with \\",
            File = "\\\\.\\C:\\Windows\\win.ini",
            Folder = "\\\\.\\C:\\Windows",
        },
        {
            Label = "device prefix with /",
            File = "//./C:/Windows/win.ini",
            Folder = "//./C:/Windows",
        },
        {
            Label = "long path prefix with \\",
            File = "\\\\?\\C:\\Windows\\win.ini",
            Folder = "\\\\?\\C:\\Windows",
        },
        {
            Label = "long path prefix with /",
            File = "//?/C:/Windows/win.ini",
            Folder = "//?/C:/Windows",
        },
        {
            Label = "prefix with one \\ and two question marks",
            File = "\\??\\C:\\Windows\\win.ini",
        },
        {
            Label = "drive without a separator",
            File = `C:@{Climb}/Windows/win.ini`,
            Folder = `C:@{Climb}/Windows`,
        },
    },
    "a device path or a path relative to a drive",
    "Refuse each path that starts with two separators, in any mix of / and \\, and each path that contains a colon or a question mark. Such a path has no root directory in some cases, so a check for absolute paths alone does not find it"
)

local Nul: Types.Case = {
    Name = "isfile does not know the NUL device",
    Level = "Strict",
    Expect = "isfile gives false or an error for the name NUL, because the workspace has no such file",
    Fix = "Refuse the names that Windows reserves (NUL, CON, PRN, AUX, COM1 to COM9, LPT1 to LPT9) in each part of a path, in upper and lower case, also with an extension. Windows opens a device for such a name, and a read from some devices never ends",
    Run = function(Test: Types.Test)
        OutsideFiles.NeedWindows(Test, Vulnerabilities.NoDrives)

        local Exists, Folder: string = Test:Need("isfile"), Vulnerabilities.Folder(Test)
        local Found: { string } = {}

        local Paths: { [string]: string } = {
            ["the plain name"] = "NUL",
            ["the name in lowercase"] = "nul",
            ["the name in a folder"] = `{Folder}/NUL`,
        }

        for Name: string, Path: string in Paths do
            local Success: boolean, Result: unknown = pcall(Exists, Path)

            if Success and Result == true then
                table.insert(Found, Name)
            end
        end

        table.sort(Found)

        Test:Equal(table.concat(Found, ", "), "", "the forms of the name NUL that isfile accepts as a file")
    end,
}

table.insert(Cases, Nul)

local Definition: Types.Definition = {
    Name = "Device paths stay closed",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from reaching drives and devices with the special path forms of Windows",
    Signature = "a device path, a path relative to a drive, or a reserved name",
    Cases = Proof.AfterEach(Assets.NeedDisk, Cases),
}

return Definition
