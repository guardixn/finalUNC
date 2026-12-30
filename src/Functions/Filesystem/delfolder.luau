local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"delfolder">

local Definition: Types.Definition = {
    Name = "delfolder",
    Category = "Filesystem",
    Tier = "Standard",
    Aliases = { "deletefolder" },
    Purpose = "Deletes a folder in the workspace and all that is in it",
    Signature = "delfolder(Path: string): ()",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "deletes an empty folder",
            Level = "Core",
            Expect = "isfolder gives false as soon as delfolder returns",
            Fix = "Delete the resolved path with std::filesystem::remove_all before you return, and check the error code. If it deleted more than the path, the resolve step loses the last part of the path or does not find it and gives the workspace. Raise an error instead, and never delete the workspace itself",
            Run = function(Test: Test)
                local Folder: string, Outer: string = Filesystem.Nested(Test)

                Test:Runs("delfolder on an empty folder", Test.Target, Filesystem.Guard(Test, Folder, "isfolder"))
                Test:False(Filesystem.Sees(Test:Need("isfolder"), Folder), "isfolder after the delete")

                local Result = Filesystem.Call(Test, "isfolder", Outer)

                Test:True(Result, "isfolder on the folder that had the deleted folder in it")
            end,
        },
        {
            Name = "deletes a folder with a file",
            Level = "Core",
            Expect = "the folder and the file in it are gone",
            Fix = "RemoveDirectoryW and rmdir fail if the folder is not empty. Use std::filesystem::remove_all",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Nested(Test)

                Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "a.txt"), "content")
                Test:Runs("delfolder on a folder with a file", Test.Target, Filesystem.Guard(Test, Folder, "isfolder"))
                Test:False(Filesystem.Sees(Test:Need("isfolder"), Folder), "isfolder after the delete")

                local IsFound: boolean = Filesystem.Sees(Test:Need("isfile"), Filesystem.Inside(Folder, "a.txt"))

                Test:False(IsFound, "isfile on the file that was in the folder")
            end,
        },
        {
            Name = "keeps a folder with a similar name",
            Level = "Core",
            Expect = "delfolder on One keeps OneMore and the file in it",
            Fix = "Use the exact path. Do not delete each entry that starts with the name",
            Run = function(Test: Test)
                local Folder: string, Outer: string = Filesystem.Nested(Test)
                local Other: string = Filesystem.Inside(Outer, "More")

                Filesystem.Call(Test, "makefolder", Other)
                Filesystem.Call(Test, "writefile", Filesystem.Inside(Other, "keep.txt"), "keep")
                Test:Runs("delfolder on an existing folder", Test.Target, Filesystem.Guard(Test, Folder, "isfolder"))
                Test:False(Filesystem.Sees(Test:Need("isfolder"), Folder), "isfolder on the deleted folder")
                Filesystem.Holds(Test, Filesystem.Inside(Other, "keep.txt"), "keep", "the file in the other folder")
            end,
        },
        {
            Name = "deletes all levels",
            Level = "Strict",
            Expect = "files and folders two levels below the folder are gone",
            Fix = "Delete with recursion, the content before the folder. A loop over the direct files only leaves the deeper levels",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Nested(Test)
                local One: string = Filesystem.Inside(Folder, "One")
                local Two: string = Filesystem.Inside(One, "Two")

                Filesystem.Call(Test, "makefolder", One)
                Filesystem.Call(Test, "makefolder", Two)
                Filesystem.Call(Test, "writefile", Filesystem.Inside(One, "b.txt"), "b")
                Filesystem.Call(Test, "writefile", Filesystem.Inside(Two, "deep.txt"), "deep")
                Test:Runs(
                    "delfolder on a folder with two levels",
                    Test.Target,
                    Filesystem.Guard(Test, Folder, "isfolder")
                )
                Test:False(
                    Filesystem.Sees(Test:Need("isfile"), Filesystem.Inside(Two, "deep.txt")),
                    "isfile on the deepest file"
                )
                Test:False(Filesystem.Sees(Test:Need("isfolder"), Folder), "isfolder after the delete")
            end,
        },
        {
            Name = "new folder at the same path is empty",
            Level = "Strict",
            Expect = "makefolder works directly after delfolder, and the new folder has no old files",
            Fix = "Finish the delete before you return and close all search handles. Windows keeps a folder with an open handle, and then the next makefolder fails",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Nested(Test)

                Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "a.txt"), "content")
                Test:Runs("delfolder on an existing folder", Test.Target, Filesystem.Guard(Test, Folder, "isfolder"))
                Filesystem.Call(Test, "makefolder", Folder)
                Test:True(Filesystem.Call(Test, "isfolder", Folder), "isfolder on the new folder")
                Test:False(
                    Filesystem.Sees(Test:Need("isfile"), Filesystem.Inside(Folder, "a.txt")),
                    "isfile on the old file"
                )
            end,
        },
    }),
}

return Definition
