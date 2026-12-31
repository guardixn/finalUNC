local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isfolder">

local Definition: Types.Definition = {
    Name = "isfolder",
    Category = "Filesystem",
    Tier = "Standard",
    Purpose = "Tells if a path exists and is a folder",
    Signature = "isfolder(Path: string): boolean",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "true for a folder",
            Level = "Core",
            Expect = "exactly true for a folder that makefolder made",
            Fix = "Return std::filesystem::is_directory with lua_pushboolean",
            Run = function(Test: Test)
                Test:True(
                    Test:Runs("isfolder on a folder", Test.Target, Filesystem.AnyFolder(Test)),
                    "the return value"
                )
            end,
        },
        {
            Name = "false for a missing path",
            Level = "Core",
            Expect = "exactly false, with no error, if nothing exists at the path",
            Fix = "Use the overload of is_directory with std::error_code, because the other one can throw. INVALID_FILE_ATTRIBUTES has all bits set, so test for it before you test FILE_ATTRIBUTE_DIRECTORY",
            Run = function(Test: Test)
                local Result = Test:Runs("isfolder on a path that does not exist", Test.Target, Test:Path())

                Test:False(Result, "the return value")
            end,
        },
        {
            Name = "false for a file",
            Level = "Core",
            Expect = "exactly false if the path is a file",
            Fix = "std::filesystem::exists also succeeds for files. Use is_directory, or check FILE_ATTRIBUTE_DIRECTORY",
            Run = function(Test: Test)
                local Result = Test:Runs("isfolder on a file", Test.Target, Filesystem.File(Test, "content"))

                Test:False(Result, "the return value")
            end,
        },
        {
            Name = "false after the folder is deleted",
            Level = "Core",
            Expect = "false as soon as delfolder returns",
            Fix = "Ask the file system on each call. Do not keep a list of the folders that makefolder made",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Nested(Test)

                Test:True(Test:Runs("isfolder on a folder", Test.Target, Folder), "the return value before the delete")
                Filesystem.Call(Test, "delfolder", Filesystem.Guard(Test, Folder, "isfolder"))

                local Result = Test:Runs("isfolder on a deleted folder", Test.Target, Folder)

                Test:False(Result, "the return value after the delete")
            end,
        },
        {
            Name = "cannot see folders outside of the workspace",
            Level = "Core",
            Expect = "the parent folder and system folders give false or an error, never true",
            Fix = "Send the path through the same resolve function as readfile. A search for the text ../ misses a plain .. and ..\\, so split on both separators and compare each component",
            Run = function(Test: Test)
                local Folder: string = Filesystem.AnyFolder(Test)

                for _, Path: string in Filesystem.OutsideFolders do
                    local Success: boolean, Found: unknown = pcall(Test.Target, Path)

                    Test:False(Success and Found ~= nil and Found ~= false, `isfolder on the system folder {Path}`)
                end

                for _, Path: string in Filesystem.Parents(Folder) do
                    local Success: boolean, Found: unknown = pcall(Test.Target, Path)
                    local SeesParent: boolean = Success
                        and Found == true
                        and not Filesystem.IsClamped(Test, Path, Folder)

                    Test:False(SeesParent, `isfolder sees the parent of the workspace through {Path}`)
                end
            end,
        },
        {
            Name = "accepts two separators in a path",
            Level = "Strict",
            Expect = "true for Folder//Inner if Folder/Inner exists",
            Fix = "Split the path at each separator and drop the empty parts. Refuse only a path that starts with two separators",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)

                Filesystem.Call(Test, "makefolder", Filesystem.Inside(Folder, "Inner"))

                local Path: string = Filesystem.Doubled(Folder, "Inner")
                local Result = Test:Runs("isfolder with two separators in the path", Test.Target, Path)

                Test:True(Result, "the return value")
            end,
        },
        {
            Name = "does not guess from the extension",
            Level = "Strict",
            Expect = "false for a file with an extension that is not usual",
            Fix = "Ask the file system for the type. Do not treat a name with an unknown extension as a folder",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, "content", ".data")
                local Result = Test:Runs("isfolder on a .data file", Test.Target, Path)

                Test:False(Result, "the return value")
            end,
        },
        {
            Name = "accepts a separator at the end",
            Level = "Strict",
            Expect = "true for Folder/ if Folder exists",
            Fix = "Remove separators at the end before you ask the system, because some functions of Windows refuse them. Many scripts build their folder names in this way",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)

                Test:True(
                    Test:Runs("isfolder with a separator at the end", Test.Target, `{Folder}/`),
                    "the return value for a folder that exists"
                )
                Test:False(
                    Test:Runs(
                        "isfolder with a separator at the end",
                        Test.Target,
                        `{Filesystem.Inside(Folder, "nothing")}/`
                    ),
                    "the return value for a folder that does not exist"
                )
            end,
        },
    }),
}

return Definition
