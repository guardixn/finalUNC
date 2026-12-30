local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"delfile">

local Definition: Types.Definition = {
    Name = "delfile",
    Category = "Filesystem",
    Tier = "Standard",
    Aliases = { "deletefile" },
    Purpose = "Deletes one file from the workspace",
    Signature = "delfile(Path: string): ()",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "file is gone at once",
            Level = "Core",
            Expect = "after delfile returns, isfile gives false and readfile raises an error",
            Fix = "Call DeleteFileW or unlink on the resolved path before you return, and check the result. Do not start the delete on another thread. If it deleted more than the path, the resolve step loses the last part of the path or does not find it and gives the workspace. Raise an error instead",
            Run = function(Test: Test)
                local Path: string = Filesystem.Inside(Filesystem.Folder(Test), "a.txt")

                Filesystem.Call(Test, "writefile", Path, "content")
                Test:Runs("delfile on an existing file", Test.Target, Filesystem.Guard(Test, Path, "isfile"))
                Test:False(Filesystem.Sees(Test:Need("isfile"), Path), "isfile after the delete")
                Test:Rejects("readfile after the delete", Test:Need("readfile"), Path)
            end,
        },
        {
            Name = "deletes only that file",
            Level = "Core",
            Expect = "delfile on a.txt keeps ab.txt in the same folder",
            Fix = "Use the exact path. Do not search with a wildcard or with the start of the name",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)

                Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "a.txt"), "first")
                Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "ab.txt"), "second")

                local Path: string = Filesystem.Guard(Test, Filesystem.Inside(Folder, "a.txt"), "isfile")

                Test:Runs("delfile on an existing file", Test.Target, Path)
                Test:False(
                    Filesystem.Sees(Test:Need("isfile"), Filesystem.Inside(Folder, "a.txt")),
                    "isfile on the deleted file"
                )
                Filesystem.Holds(Test, Filesystem.Inside(Folder, "ab.txt"), "second", "the content of the other file")
            end,
        },
        {
            Name = "does not delete a folder",
            Level = "Strict",
            Expect = "delfile with the path of an empty folder keeps the folder",
            Fix = "std::filesystem::remove and the C function remove also delete an empty folder. Check is_regular_file first, or use DeleteFileW or unlink",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Nested(Test)

                if not Test.CanRemove("delfile") then
                    Test:Skip(
                        "finalUNC could not prove that delfile deletes only the path that it gets, so it does not give it a folder"
                    )
                end

                pcall(Test.Target, Filesystem.Guard(Test, Folder, "isfolder"))
                Test:True(Filesystem.Call(Test, "isfolder", Folder), "isfolder on the folder after delfile")
            end,
        },
        {
            Name = "deletes a file right after it was read",
            Level = "Strict",
            Expect = "a file can be deleted directly after readfile and listfiles used it",
            Fix = "Close each file handle and each FindFirstFileW handle before the function returns. Windows refuses or delays the delete of a file that is still open",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)
                local Path: string = Filesystem.Inside(Folder, "a.txt")

                Filesystem.Call(Test, "writefile", Path, "content")
                Filesystem.Guard(Test, Path, "isfile")
                Filesystem.Call(Test, "readfile", Path)
                Filesystem.Call(Test, "listfiles", Folder)
                Test:Runs("delfile directly after a read", Test.Target, Path)
                Test:False(Filesystem.Sees(Test:Need("isfile"), Path), "isfile after the delete")
            end,
        },
        {
            Name = "path can be used again",
            Level = "Strict",
            Expect = "a new file at the same path has only the new content",
            Fix = "Delete the file itself. A mark in memory that says deleted, or a rename to a hidden name, leaves the old content or blocks the path",
            Run = function(Test: Test)
                local Path: string = Filesystem.Inside(Filesystem.Folder(Test), "a.txt")

                Filesystem.Call(Test, "writefile", Path, "old")
                Test:Runs("delfile on an existing file", Test.Target, Filesystem.Guard(Test, Path, "isfile"))
                Filesystem.Call(Test, "writefile", Path, "new")
                Filesystem.Holds(Test, Path, "new", "the content of the new file")
            end,
        },
    }),
}

return Definition
