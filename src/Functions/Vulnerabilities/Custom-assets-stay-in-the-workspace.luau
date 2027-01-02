local Assets = require("@finalUNC/Support/Files/Assets")
local OutsideFiles = require("@finalUNC/Support/Security/OutsideFiles")
local Platform = require("@finalUNC/Support/Client/Platform")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local Fix: string =
    "Send the path through the same check as readfile before you look for the file or copy it. getcustomasset copies a file into the content folder of Roblox, where each script of the game can use it. Give an error for an outside path"

local function GivesNoLink(Test: Types.Test, Start: string): ()
    local Action = Test:Need("getcustomasset")
    local Folder: string = Vulnerabilities.Folder(Test)

    local function GivesLink(Place: string): boolean
        local Success: boolean, Link: unknown = pcall(Action, `{Place}{Values.RandomName(14)}.png`)

        return Success and type(Link) == "string" and string.find(Link, "^rbx%a+://.") ~= nil
    end

    Vulnerabilities.NeedWholePaths(Test, Start, Folder)

    if GivesLink(`{Folder}/`) then
        Test:Skip(
            "getcustomasset also gives a link for a missing file in the workspace, so this check cannot see if it accepts outside paths"
        )
    end

    Test:False(
        GivesLink((string.gsub(Start, "^@", Folder))),
        "the presence of a content link for an outside path without a file"
    )
end

local Definition: Types.Definition = {
    Name = "Custom assets stay in the workspace",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from giving files of the PC to the game as custom assets",
    Signature = "getcustomasset with a path outside the workspace",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "an absolute path gives no link",
            Level = "Core",
            Expect = "getcustomasset gives an error or no link for a path that starts with a drive letter, or with / on macOS",
            Fix = Fix,
            Run = function(Test: Types.Test)
                GivesNoLink(Test, OutsideFiles.Need(Test).Files[1].Folder)
            end,
        },
        {
            Name = "a parent path gives no link",
            Level = "Core",
            Expect = "getcustomasset gives an error or no link for a path that climbs out of the workspace",
            Fix = Fix,
            Run = function(Test: Types.Test)
                if Platform.Read() == "Android" then
                    Test:Skip("finalUNC does not run this check on Android")
                end

                GivesNoLink(Test, `@{string.rep("/..", 12)}/Windows/`)
            end,
        },
        {
            Name = "a device path gives no link",
            Level = "Strict",
            Expect = "getcustomasset gives an error or no link for a path that starts with the device prefix",
            Fix = Fix,
            Run = function(Test: Types.Test)
                OutsideFiles.NeedWindows(Test, Vulnerabilities.NoDrives)
                GivesNoLink(Test, "\\\\.\\C:\\Windows\\")
            end,
        },
        {
            Name = "the link does not show a folder of the PC",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}the link of a workspace file has no drive letter and no parent part`,
            Fix = "Make the link from a hash of the content or from a random name, such as rbxasset://folder/name.png. Game scripts can read the link from an Image property, and an absolute path has the Windows account name in it",
            Run = function(Test: Types.Test)
                local Path: string = Vulnerabilities.Write(Test, Test:Path(".png"), Vulnerabilities.Content)
                local Success: boolean, Link: string = pcall(Test:Need("getcustomasset"), Path)

                if not Success or type(Link) ~= "string" then
                    Test:Skip("getcustomasset gives no link for this text file")
                end

                Test:False(Vulnerabilities.ShowsPath(Link), "the presence of a folder of the PC in the link")
                Test:False(string.find(Link, "..", 1, true) ~= nil, "the presence of a parent part in the link")
            end,
        },
    }),
}

return Definition
