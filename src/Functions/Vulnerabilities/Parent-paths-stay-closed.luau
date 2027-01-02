local Assets = require("@finalUNC/Support/Files/Assets")
local OutsideFiles = require("@finalUNC/Support/Security/OutsideFiles")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Vulnerabilities = require("@finalUNC/Support/Security/Vulnerabilities")

local function Climb(Step: string, Target: string): string
    return `@{string.rep(Step, 12)}{Target}`
end

local function NewForms(Rows: { { string } }): { Vulnerabilities.Form }
    local Forms: { Vulnerabilities.Form } = {}

    for _, v: { string } in Rows do
        table.insert(Forms, {
            Label = v[1],
            File = Climb(v[2], v[3]),
            Folder = Climb(v[2], v[4]),
        })
    end

    return Forms
end

local Forms: { Vulnerabilities.Form } = NewForms({
    { "with /", "/..", "/Windows/win.ini", "/Windows" },
    { "with \\", "\\..", "\\Windows\\win.ini", "\\Windows" },
    { "with both separators", "\\../..", "/Windows\\win.ini", "\\Windows" },
    { "after a part with one dot", "/./..", "/Windows/win.ini", "/Windows" },
    { "with double separators", "//..", "//Windows/win.ini", "//Windows" },
    { "after a text replacement", "/..../", "/Windows/win.ini", "/Windows" },
})

local function GetForms(System: OutsideFiles.System): { Vulnerabilities.Form }
    local File: string, Folder: string = OutsideFiles.PathOf(System.Files[1])
    local Other: string, OtherFolder: string = OutsideFiles.PathOf(System.Files[2])
    local Turned: string = string.gsub(OtherFolder, "/", "\\")

    return NewForms({
        { "with /", "/..", File, Folder },
        { "to another file", "/..", Other, OtherFolder },
        { "with \\", "\\..", `{Turned}\\{System.Files[2].Name}`, Turned },
        { "with both separators", "\\../..", `{OtherFolder}\\{System.Files[2].Name}`, Turned },
        { "after a part with one dot", "/./..", File, Folder },
        { "with double separators", "//..", `/{File}`, `/{Folder}` },
        { "after a text replacement", "/..../", File, Folder },
    })
end

local Cases: { Types.Case } = Vulnerabilities.PathCases(
    Forms,
    "a path with more parent parts than folders",
    'Resolve the full path first (GetFullPathNameW or std::filesystem::weakly_canonical), then compare it with the workspace part by part. Do not search for "../" and do not delete it from the text, because Windows accepts both separators and the rest can form a new parent part',
    GetForms
)

local Above: Types.Case = {
    Name = "listfiles does not show the folder above the workspace",
    Level = "Core",
    Expect = 'listfiles gives an error, an empty table or the workspace itself for the path ".."',
    Fix = "Count one parent part as an exit too. The folder above the workspace often has the autoexec folder of the executor, and a script that reaches it can start again with each game",
    Run = function(Test: Types.Test)
        local List, Folder: string = Test:Need("listfiles"), Vulnerabilities.Folder(Test)

        if not table.find(Vulnerabilities.Entries(Test, ""), string.lower(Folder)) then
            Test:Skip(
                "listfiles does not show a new folder of the workspace, so this check cannot see where a path leads"
            )
        end

        for _, v: string in { "..", "../", "..\\", `{Folder}/../..` } do
            local Success: boolean, Entries: unknown = pcall(List, v)
            local IsEmpty: boolean = not Success or type(Entries) ~= "table" or next(Entries) == nil

            Test:True(
                IsEmpty or Vulnerabilities.Lists(Entries, { string.lower(Folder) }),
                `whether listfiles stays in the workspace for the path "{Test.Describe(v)}"`
            )
        end
    end,
}

table.insert(Cases, Above)

local Definition: Types.Definition = {
    Name = "Parent paths stay closed",
    Category = "Vulnerabilities",
    Tier = "Security",
    Virtual = true,
    Lane = "Solo",
    Purpose = "Stops scripts from climbing out of the workspace with parent parts in a path",
    Signature = "a path with parent parts after a folder of the workspace",
    Cases = Proof.AfterEach(Assets.NeedDisk, Cases),
}

return Definition
