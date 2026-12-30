local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"movefile">

local Definition: Types.Definition = {
    Name = "movefile",
    Category = "Filesystem",
    Tier = "Optional",
    Purpose = "Moves a file to another path in the workspace",
    Signature = "movefile(Path: string, NewPath: string): ()",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "moves a file to another folder with a new name",
            Level = "Core",
            Expect = "One/a.txt is gone, and Two/b.txt has the same 525 binary bytes",
            Fix = "Resolve both arguments from the workspace, then use one MoveFileExW or std::filesystem::rename call. The second argument is a complete path with the file name. Do not resolve it from the folder of the first one",
            Run = function(Test: Test)
                local One: string, Two: string = Filesystem.Folder(Test), Filesystem.Folder(Test)

                Filesystem.Call(Test, "writefile", Filesystem.Inside(One, "a.txt"), Filesystem.Binary)
                Filesystem.MoveKeepsBytes(Test, Filesystem.Inside(One, "a.txt"), Filesystem.Inside(Two, "b.txt"))
            end,
        },
        {
            Name = "existing new path loses no data",
            Level = "Strict",
            Expect = "an error with both files unchanged, or no error with the moved file at the new path",
            Fix = "Check if the new path exists before you change anything, and raise an error. Do not delete the source if the move fails",
            Run = Filesystem.MoveOntoFile,
        },
        {
            Name = "missing target folder loses no data",
            Level = "Strict",
            Expect = "the folder is made and the file moves, or an error with the file still at the old path",
            Fix = "Call create_directories on the parent of the new path before the move. If you copy the file, check that the copy is complete before you delete the source",
            Run = function(Test: Test)
                Filesystem.Prove(Test)

                local From: string = Filesystem.Inside(Filesystem.Folder(Test), "a.txt")
                local To: string = Filesystem.Inside(Filesystem.NewPath(Test, "delfolder"), "b.txt")

                Filesystem.Call(Test, "writefile", From, "content")

                local HasMoved: boolean = pcall(Test.Target, From, Filesystem.Free(Test, To))
                local Place: string = HasMoved and "new path, after success" or "old path, after the error"

                Filesystem.Holds(Test, HasMoved and To or From, "content", `the file at the {Place}`)
            end,
        },
        {
            Name = "missing file makes nothing",
            Level = "Strict",
            Expect = "a move of a file that does not exist makes no file at the new path",
            Fix = "Check that the source is a file before you open the new path for writing. Raise an error if it is not",
            Run = Filesystem.MoveMissing,
        },
    }),
}

return Definition
