local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isfile">

local Definition: Types.Definition = {
    Name = "isfile",
    Category = "Filesystem",
    Tier = "Standard",
    Purpose = "Tells if a path exists and is a file",
    Signature = "isfile(Path: string): boolean",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "true for a file",
            Level = "Core",
            Expect = "exactly true for a file that writefile made",
            Fix = "Return std::filesystem::is_regular_file with lua_pushboolean. A return of 1 or of the file size is not a boolean",
            Run = function(Test: Test)
                Test:True(
                    Test:Runs("isfile on a file", Test.Target, Filesystem.File(Test, "content")),
                    "the return value"
                )
            end,
        },
        {
            Name = "false for a missing path",
            Level = "Core",
            Expect = "exactly false, with no error, if nothing exists at the path",
            Fix = "Use the overload of is_regular_file with std::error_code, because the other one can throw. Push false, not nil",
            Run = function(Test: Test)
                local Result = Test:Runs("isfile on a path that does not exist", Test.Target, Test:Path(".txt"))

                Test:False(Result, "the return value")
            end,
        },
        {
            Name = "false for a folder",
            Level = "Core",
            Expect = "exactly false if the path is a folder",
            Fix = "std::filesystem::exists and GetFileAttributesW also succeed for folders. Use is_regular_file, or check FILE_ATTRIBUTE_DIRECTORY",
            Run = function(Test: Test)
                Test:False(Test:Runs("isfile on a folder", Test.Target, Filesystem.AnyFolder(Test)), "the return value")
            end,
        },
        {
            Name = "true for an empty file",
            Level = "Core",
            Expect = "a file with zero bytes is a file",
            Fix = "Do not use the size of the file, or a read of its first byte, to decide if it exists",
            Run = function(Test: Test)
                Test:True(
                    Test:Runs("isfile on an empty file", Test.Target, Filesystem.File(Test, "")),
                    "the return value"
                )
            end,
        },
        {
            Name = "cannot see files outside of the workspace",
            Level = "Core",
            Expect = "a path to a system file gives false or an error, never true",
            Fix = "Send the path through the same resolve function as readfile. Many executors protect readfile and writefile but forget isfile, and then a script can find out which programs are installed",
            Run = function(Test: Test)
                for _, Path: string in Filesystem.Paths(Filesystem.AnyFolder(Test)) do
                    local Success: boolean, Found: unknown = pcall(Test.Target, Path)

                    Test:False(Success and Found ~= nil and Found ~= false, `isfile on the system file {Path}`)
                end
            end,
        },
        {
            Name = "false inside of a missing folder",
            Level = "Strict",
            Expect = "false, with no error, if the parent folder does not exist",
            Fix = "Windows gives ERROR_PATH_NOT_FOUND here and not ERROR_FILE_NOT_FOUND. Treat both, and ENOTDIR on other systems, as false",
            Run = function(Test: Test)
                local Path: string = `{Test:Path()}/a.txt`
                local Result = Test:Runs("isfile in a folder that does not exist", Test.Target, Path)

                Test:False(Result, "the return value")
            end,
        },
        {
            Name = "accepts two separators in a path",
            Level = "Strict",
            Expect = "true for Folder//a.txt if Folder/a.txt exists",
            Fix = "Split the path at each separator and drop the empty parts. A script that gets false here writes its settings again and loses the old ones",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)

                Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "a.txt"), "content")

                local Path: string = Filesystem.Doubled(Folder, "a.txt")
                local Result = Test:Runs("isfile with two separators in the path", Test.Target, Path)

                Test:True(Result, "the return value")
            end,
        },
        {
            Name = "does not guess from the extension",
            Level = "Strict",
            Expect = "false for a folder with a name that ends with .txt",
            Fix = "Ask the file system for the type. Do not decide from a dot in the name",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test, ".txt")
                local Result = Test:Runs("isfile on a folder with .txt in its name", Test.Target, Folder)

                Test:False(Result, "the return value")
            end,
        },
    }),
}

return Definition
