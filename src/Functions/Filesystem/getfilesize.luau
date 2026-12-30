local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getfilesize">

local Definition: Types.Definition = {
    Name = "getfilesize",
    Category = "Filesystem",
    Tier = "Optional",
    Purpose = "Returns the size of a file in bytes",
    Signature = "getfilesize(Path: string): number",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "gives the size in bytes",
            Level = "Core",
            Expect = "a file with 12345 as its text has a size of 5",
            Fix = "Return std::filesystem::file_size of the resolved path with lua_pushnumber. Do not return the space that the file uses on the disk",
            Run = function(Test: Test)
                local Result = Test:Runs("getfilesize on a file", Test.Target, Filesystem.File(Test, "12345"))

                Test:Equal(Result, 5, "the return value")
            end,
        },
        {
            Name = "empty file has size 0",
            Level = "Core",
            Expect = "the number 0, not nil and not an error",
            Fix = "A size of 0 is a correct result. Use the error code to find a failure, not the size",
            Run = function(Test: Test)
                local Result = Test:Runs("getfilesize on an empty file", Test.Target, Filesystem.File(Test, ""))

                Test:Equal(Result, 0, "the return value")
            end,
        },
        {
            Name = "counts bytes on the disk",
            Level = "Core",
            Expect = "525 for a file with 525 binary bytes",
            Fix = "A larger number means that writefile uses text mode and stores each line break as two bytes, so repair writefile. A smaller number means that getfilesize counts UTF-8 letters or stops at a zero byte",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, Filesystem.Binary, ".bin")
                local Result = Test:Runs("getfilesize on a binary file", Test.Target, Path)

                Test:Equal(Result, 525, "the return value")
            end,
        },
        {
            Name = "sees a longer file",
            Level = "Strict",
            Expect = "the size grows from 5 to 8 after an append of 3 bytes",
            Fix = "Ask the file system on each call. FindFirstFileW can give an old size from the folder entry, so open the file and use GetFileSizeEx",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, "12345")
                local Result = Test:Runs("getfilesize before the append", Test.Target, Path)

                Test:Equal(Result, 5, "the size before the append")
                Filesystem.Call(Test, "appendfile", Path, "678")
                Test:Equal(Test:Runs("getfilesize after the append", Test.Target, Path), 8, "the size after the append")
            end,
        },
        {
            Name = "missing file raises an error",
            Level = "Strict",
            Expect = "an error if the file does not exist, not 0 and not -1",
            Fix = "file_size with std::error_code returns the largest number if it fails. Check the error code and call luaL_error",
            Run = function(Test: Test)
                Test:Rejects("getfilesize on a file that does not exist", Test.Target, Test:Path(".txt"))
            end,
        },
    }),
}

return Definition
