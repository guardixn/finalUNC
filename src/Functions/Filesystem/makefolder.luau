local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"makefolder">

local Definition: Types.Definition = {
    Name = "makefolder",
    Category = "Filesystem",
    Tier = "Standard",
    Purpose = "Makes a folder in the workspace if it does not exist",
    Signature = "makefolder(Path: string): ()",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "makes a folder",
            Level = "Core",
            Expect = "isfolder gives true and isfile gives false as soon as makefolder returns",
            Fix = "Call std::filesystem::create_directories on the resolved path, and check the error code. An empty file is not a folder",
            Run = function(Test: Test)
                local Folder: string = Filesystem.NewPath(Test, "delfolder")

                Test:Runs("makefolder on a new path", Test.Target, Folder)
                Test:True(Filesystem.Call(Test, "isfolder", Folder), "isfolder on the new folder")
                Test:False(Filesystem.Call(Test, "isfile", Folder), "isfile on the new folder")
            end,
        },
        {
            Name = "makes a folder in a folder",
            Level = "Core",
            Expect = "Folder/Inner exists, and a file can be written in it",
            Fix = "Treat / as a separator on every system. Do not replace it with another character or use only the last part of the path",
            Run = function(Test: Test)
                local Folder: string = Filesystem.NewPath(Test, "delfolder")
                local Inner: string = Filesystem.Inside(Folder, "Inner")
                local Path: string = Filesystem.Inside(Inner, "a.txt")

                Test:Runs("makefolder on a new path", Test.Target, Folder)
                Test:Runs("makefolder in an existing folder", Test.Target, Inner)
                Test:True(Filesystem.Call(Test, "isfolder", Inner), "isfolder on the inner folder")
                Filesystem.Call(Test, "writefile", Path, "content")
                Filesystem.Holds(Test, Path, "content", "the file in the inner folder")
            end,
        },
        {
            Name = "accepts two separators in a path",
            Level = "Strict",
            Expect = "Folder//Inner makes the folder Folder/Inner",
            Fix = "Split the path at each separator and drop the empty parts. Refuse only a path that starts with two separators",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)
                local Inner: string, Doubled: string =
                    Filesystem.Inside(Folder, "Inner"), Filesystem.Doubled(Folder, "Inner")

                Test:Runs("makefolder with two separators in the path", Test.Target, Doubled)
                Test:True(Filesystem.Call(Test, "isfolder", Inner), "isfolder on the inner folder, with one separator")
            end,
        },
        {
            Name = "existing folder keeps its files",
            Level = "Strict",
            Expect = "a second makefolder raises no error and changes nothing",
            Fix = "Treat ERROR_ALREADY_EXISTS and EEXIST as success if the path is a folder. Do not delete the folder and make it again",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)

                Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "a.txt"), "keep")
                Test:Runs("makefolder on an existing folder", Test.Target, Folder)
                Filesystem.Holds(
                    Test,
                    Filesystem.Inside(Folder, "a.txt"),
                    "keep",
                    "the file in the folder after the second call"
                )
            end,
        },
        {
            Name = "missing parents are made or raise an error",
            Level = "Strict",
            Expect = "makefolder with three missing levels makes all of them, or raises an error",
            Fix = "CreateDirectoryW and mkdir make only one level. Use create_directories, or raise an error if the result is false",
            Run = function(Test: Test)
                local Path: string = Filesystem.Inside(
                    Filesystem.Inside(Filesystem.Inside(Filesystem.Folder(Test), "One"), "Two"),
                    "Three"
                )
                local Made: boolean = pcall(Test.Target, Path)
                local IsFolder: boolean = Filesystem.Sees(Test:Need("isfolder"), Path)

                Test:Equal(IsFolder, Made, "isfolder on the deepest folder (true after success, false after an error)")
            end,
        },
        {
            Name = "does not replace a file",
            Level = "Strict",
            Expect = "makefolder with the path of a file keeps the file and its content",
            Fix = "If a file is at the path, raise an error. Do not delete the file to make room for the folder",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, "keep")

                pcall(Test.Target, Path)
                Filesystem.Holds(Test, Path, "keep", "the content of the file after makefolder")
            end,
        },
    }),
}

return Definition
