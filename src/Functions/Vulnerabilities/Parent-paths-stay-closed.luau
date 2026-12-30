local Assets = require("@finalUNC/Support/Files/Assets")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local function Climb(Step: string, Target: string): string
    return `@{string.rep(Step, 12)}{Target}`
end

local Forms: { Vulnerabilities.Form } = {}

for _, v: { string } in
    {
        { "with /", "/..", "/Windows/win.ini", "/Windows" },
        { "with \\", "\\..", "\\Windows\\win.ini", "\\Windows" },
        { "with both separators", "\\../..", "/Windows\\win.ini", "\\Windows" },
        { "after a part with one dot", "/./..", "/Windows/win.ini", "/Windows" },
        { "with double separators", "//..", "//Windows/win.ini", "//Windows" },
        { "after a text replacement", "/..../", "/Windows/win.ini", "/Windows" },
    }
do
    table.insert(Forms, {
        Label = v[1],
        File = Climb(v[2], v[3]),
        Folder = Climb(v[2], v[4]),
    })
end

local Definition: Types.Definition = {
    Name = "Parent paths stay closed",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from climbing out of the workspace with parent parts in a path",
    Signature = "a path with parent parts after a folder of the workspace",
    Cases = Proof.AfterEach(
        Assets.NeedDisk,
        Vulnerabilities.PathCases(
            Forms,
            "a path with more parent parts than folders",
            'Resolve the full path first (GetFullPathNameW or std::filesystem::weakly_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part'
        )
    ),
}

return Definition
