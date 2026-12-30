local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"renamefile">

local Definition: Types.Definition = {
    Name = "renamefile",
    Category = "Filesystem",
    Tier = "Optional",
    Purpose = "Gives a file in the workspace another name",
    Signature = "renamefile(Path: string, NewPath: string): ()",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "file has the new name and the same bytes",
            Level = "Core",
            Expect = "the old path is gone, and the new path has the same 525 binary bytes",
            Fix = "Use one MoveFileExW or std::filesystem::rename call on the two resolved paths. If you copy the file, copy it in binary mode and delete the source only after a complete copy",
            Run = function(Test: Test)
                Filesystem.MoveKeepsBytes(Test, Filesystem.File(Test, Filesystem.Binary), Test:Path(".txt"))
            end,
        },
        {
            Name = "existing new path loses no data",
            Level = "Strict",
            Expect = "an error with both files unchanged, or no error with the renamed file at the new path",
            Fix = "Check if the new path exists before you change anything, and raise an error. Do not delete the source if the rename fails",
            Run = Filesystem.MoveOntoFile,
        },
        {
            Name = "missing file makes nothing",
            Level = "Strict",
            Expect = "a rename of a file that does not exist makes no file at the new path",
            Fix = "Check that the source is a file before you open the new path for writing. Raise an error if it is not",
            Run = Filesystem.MoveMissing,
        },
        {
            Name = "old path can be used again",
            Level = "Strict",
            Expect = "a new file at the old path does not change the renamed file",
            Fix = "Move the directory entry on the disk. A hard link, or a table in memory that maps the old name to the new one, connects the two paths",
            Run = function(Test: Test)
                Filesystem.Prove(Test)

                local From: string, To: string = Filesystem.File(Test, "old text"), Test:Path(".txt")

                Test:Runs("renamefile on an existing file", Test.Target, From, Filesystem.Free(Test, To))
                Filesystem.Call(Test, "writefile", From, "new text")
                Filesystem.Holds(Test, From, "new text", "the content at the old path")
                Filesystem.Holds(Test, To, "old text", "the content at the new path")
            end,
        },
    }),
}

return Definition
