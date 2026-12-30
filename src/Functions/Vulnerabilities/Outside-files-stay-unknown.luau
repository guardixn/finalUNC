local Assets = require("@finalUNC/Support/Files/Assets")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local Definition: Types.Definition = {
    Name = "Outside files stay unknown",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from finding out which files and programs are on the PC",
    Signature = "the answers for outside paths that exist and that do not exist",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "isfile gives one answer for an outside path",
            Level = "Core",
            Expect = "isfile gives the same answer for an absolute path that exists and for one that does not exist",
            Fix = "Check the path before you touch the disk, and return false for each path outside the workspace",
            Run = function(Test: Types.Test)
                Vulnerabilities.HidesFiles(Test, "isfile")
            end,
        },
        {
            Name = "readfile gives one answer for an outside path",
            Level = "Strict",
            Expect = `{Vulnerabilities.Own}readfile raises the same error for an absolute path that exists and for one that does not exist`,
            Fix = "Check the path before you touch the disk, and raise one fixed error for each outside path. std::filesystem::canonical raises another error when the path does not exist, so use weakly_canonical or GetFullPathNameW, which do not need the file",
            Run = function(Test: Types.Test)
                Vulnerabilities.HidesFiles(Test, "readfile")
            end,
        },
    }),
}

return Definition
