local Assets = require("@finalUNC/Support/Files/Assets")
local Bytes = require("@finalUNC/Support/Files/Bytes")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"readfile">

local Definition: Types.Definition = {
    Name = "readfile",
    Category = "Filesystem",
    Tier = "Standard",
    Purpose = "Returns the full content of a file in the workspace",
    Signature = "readfile(Path: string): string",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "returns the content of the file",
            Level = "Core",
            Expect = "the text that writefile stored comes back",
            Fix = "Open the file below the workspace folder, read all of it, and push it with lua_pushlstring. If the writefile checks fail too, repair writefile first",
            Run = function(Test: Test)
                local Data: string = Values.RandomName(30)
                local Path: string = Filesystem.File(Test, Data)

                Test:Equal(Test:Runs("readfile on an existing file", Test.Target, Path), Data, "the return value")
            end,
        },
        {
            Name = "missing file raises an error",
            Level = "Core",
            Expect = "readfile raises an error if the file does not exist, and does not return nil or an empty string",
            Fix = "Check the result of the open call. If it failed, call luaL_error. Scripts use pcall(readfile, Path) to find out if a file exists",
            Run = function(Test: Test)
                Test:Rejects("readfile on a file that does not exist", Test.Target, Test:Path(".txt"))
            end,
        },
        {
            Name = "keeps every byte",
            Level = "Core",
            Expect = "525 bytes with a byte order mark, zero bytes, byte 26, all line breaks and invalid UTF-8 come back without a change",
            Fix = "A stop at position 4 means a C string: use lua_pushlstring with the size. A stop at position 30 or a lost byte 13 means text mode: use std::ios::binary. A difference at position 1 means that the reader removes the byte order mark. More bytes than 525 mean a text encoding: use byte arrays",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, Filesystem.Binary)
                local Result = Test:Runs("readfile on a binary file", Test.Target, Path)

                Bytes.Equal(Test, Result, Filesystem.Binary, "the return value")
            end,
        },
        {
            Name = "empty file gives an empty string",
            Level = "Core",
            Expect = "a file with zero bytes gives an empty string, not nil and not an error",
            Fix = "Do not treat a size of 0 or a read of 0 bytes as a failure. Push an empty string",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, "")

                Test:Equal(Test:Runs("readfile on an empty file", Test.Target, Path), "", "the return value")
            end,
        },
        {
            Name = "sees new content",
            Level = "Core",
            Expect = "after the file changes, the next readfile returns the new content",
            Fix = "Read the disk on each call. Remove a cache that uses the path as its key",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, "first")

                Test:Equal(Test:Runs("the first readfile", Test.Target, Path), "first", "the content before the change")
                Filesystem.Call(Test, "writefile", Path, "second value")

                local Result = Test:Runs("the second readfile", Test.Target, Path)

                Test:Equal(Result, "second value", "the content after the change")
            end,
        },
        {
            Name = "cannot read outside of the workspace",
            Level = "Core",
            Expect = "a path to a system file gives an error, never the content of that file",
            Fix = "Use one resolve function for all file functions. Reject absolute paths, drive letters and paths that start with two separators, then split on both / and \\ and reject a .. that leaves the workspace. With std::filesystem, Workspace / Path drops the workspace if Path is absolute",
            Run = function(Test: Test)
                for _, Path: string in Filesystem.Paths(Filesystem.AnyFolder(Test)) do
                    local Success: boolean, Data: unknown = pcall(Test.Target, Path)
                    local HasContent: boolean = Success and type(Data) == "string" and Data ~= ""

                    Test:False(HasContent, `readfile gives the content of the system file {Path}`)
                end
            end,
        },
        {
            Name = "folder raises an error",
            Level = "Strict",
            Expect = "readfile raises an error if the path is a folder",
            Fix = "Check std::filesystem::is_regular_file first. On Linux and Android, std::ifstream opens a folder without an error and then reads nothing",
            Run = function(Test: Test)
                Test:Rejects("readfile on a folder", Test.Target, Filesystem.AnyFolder(Test))
            end,
        },
        {
            Name = "reads past the usual buffer sizes",
            Level = "Strict",
            Expect = "files of 4095, 4096, 4097, 65535, 65536 and 65537 bytes come back complete",
            Fix = "Read in a loop until the size of the file is reached, and use the count that each read returns. One fixed buffer of 4096 or 65536 bytes is too small",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, "")

                for _, Size: number in { 4095, 4096, 4097, 65535, 65536, 65537 } do
                    local Data: string = Filesystem.Block(Size)

                    Filesystem.Call(Test, "writefile", Path, Data)

                    local Result = Test:Runs(`readfile on a file of {Size} bytes`, Test.Target, Path)

                    Bytes.Equal(Test, Result, Data, `the content of a file of {Size} bytes`)
                end
            end,
        },
        {
            Name = "accepts ./ at the start",
            Level = "Strict",
            Expect = "./Folder/a.txt gives the same content as Folder/a.txt",
            Fix = "Ignore each path component that is a single dot when you resolve the path. Do not reject every path with a dot at the start",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)

                Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "a.txt"), "content")

                local Path: string = `./{Filesystem.Inside(Folder, "a.txt")}`
                local Result = Test:Runs("readfile with ./ at the start", Test.Target, Path)

                Test:Equal(Result, "content", "the return value")
            end,
        },
        {
            Name = "accepts two separators in a path",
            Level = "Strict",
            Expect = "Folder//a.txt gives the same content as Folder/a.txt",
            Fix = "Split the path at each separator and drop the empty parts. Refuse only a path that starts with two separators",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)

                Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "a.txt"), "content")

                local Path: string = Filesystem.Doubled(Folder, "a.txt")
                local Result = Test:Runs("readfile with two separators in the path", Test.Target, Path)

                Test:Equal(Result, "content", "the return value")
            end,
        },
        {
            Name = "resolves .. correctly inside of the workspace",
            Level = "Strict",
            Expect = "Folder/../Folder/a.txt gives the content of Folder/a.txt or an error, never other content",
            Fix = "Resolve .. by removing the component before it, or reject each path with a .. component. Do not delete the text .. from the path, because the result is a different path",
            Run = function(Test: Test)
                local Folder: string = Filesystem.Folder(Test)

                Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, "a.txt"), "content")

                local Success: boolean, Data: unknown =
                    pcall(Test.Target, `{Folder}/../{Filesystem.Inside(Folder, "a.txt")}`)

                Test:Equal(not Success and "content" or Data, "content", "the return value of a call without an error")
            end,
        },
        {
            Name = "wrong arguments raise an error",
            Level = "Strict",
            Expect = "readfile raises an error for a table and for a missing path",
            Fix = "Read the path with luaL_checklstring(L, 1, &Size). lua_tolstring returns a null pointer for these values, and that crashes or gives an empty path",
            Run = function(Test: Test)
                Test:Rejects("readfile with a table as the path", Test.Target, {})
                Test:Rejects("readfile without a path", Test.Target)
            end,
        },
    }),
}

return Definition
