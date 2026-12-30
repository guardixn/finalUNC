local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"appendfile">

local Definition: Types.Definition = {
    Name = "appendfile",
    Category = "Filesystem",
    Tier = "Standard",
    Purpose = "Adds a string to the end of a file and makes the file if it does not exist",
    Signature = "appendfile(Path: string, Data: string): ()",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "adds text at the end",
            Level = "Core",
            Expect = "su, then cce, then ss gives success, with nothing between the parts",
            Fix = "Open the file with std::ios::app or FILE_APPEND_DATA. If only ss is left, the open truncates the file. Do not add a line break",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, "su")

                Test:Runs("the first appendfile", Test.Target, Path, "cce")
                Test:Runs("the second appendfile", Test.Target, Path, "ss")
                Filesystem.Holds(Test, Path, "success", "the content after two appends")
            end,
        },
        {
            Name = "makes a missing file",
            Level = "Core",
            Expect = "appendfile on a path that does not exist makes the file with the data",
            Fix = "Use an open mode that creates the file: std::ios::app alone, or OPEN_ALWAYS. The mode in | out fails if there is no file",
            Run = function(Test: Test)
                local Path: string = Filesystem.NewPath(Test, "delfile", ".txt")

                Test:Runs("appendfile on a new path", Test.Target, Path, "first")
                Filesystem.Holds(Test, Path, "first", "the content of the new file")
            end,
        },
        {
            Name = "keeps every old and new byte",
            Level = "Core",
            Expect = "525 binary bytes plus the same 525 bytes give exactly 1050 bytes",
            Fix = "Write Size bytes from luaL_checklstring in binary mode. If the old part stops at position 4, the function reads the old content as a C string and writes it again. Append to the file and do not rewrite it",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, Filesystem.Binary, ".bin")

                Test:Runs("appendfile with binary data", Test.Target, Path, Filesystem.Binary)
                Filesystem.Holds(Test, Path, `{Filesystem.Binary}{Filesystem.Binary}`, "the content after the append")
            end,
        },
        {
            Name = "keeps the order of 200 appends",
            Level = "Strict",
            Expect = "200 short appends are all in the file, in the order of the calls",
            Fix = "Finish and close each write before you return. If writes run on worker threads without a queue, some are lost or change places",
            Run = function(Test: Test)
                local Path: string, Parts: { string } = Filesystem.File(Test, ""), {}

                for Index = 1, 200 do
                    table.insert(Parts, `{Index};`)
                    Test:Runs(`appendfile number {Index}`, Test.Target, Path, Parts[Index])
                end

                Filesystem.Holds(Test, Path, table.concat(Parts), "the content after 200 appends")
            end,
        },
        {
            Name = "empty data changes nothing",
            Level = "Strict",
            Expect = "an append of an empty string keeps the old content",
            Fix = "Do not use a different path for a size of 0. An open with truncation, or a rewrite with the new data only, empties the file here",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, "keep")

                Test:Runs("appendfile with an empty string", Test.Target, Path, "")
                Filesystem.Holds(Test, Path, "keep", "the content after the append")
            end,
        },
        {
            Name = "blocks dangerous extensions",
            Level = "Strict",
            Expect = "the call raises an error and makes no file for each of the 31 extensions that sUNC blocks",
            Fix = "Use the same filter as writefile, before the open. If only writefile has the filter, appendfile can still make an .exe file",
            Run = Filesystem.BlockedExtensions,
        },
        {
            Name = "blocks disguised extensions",
            Level = "Strict",
            Expect = "uppercase letters, a dot or a space at the end, or a zero byte do not get an .exe file past the filter",
            Fix = "Clean the name before you compare: reject a zero byte, remove dots and spaces at the end, and change the extension to lowercase. Share this code with writefile",
            Run = Filesystem.DisguisedExtensions,
        },
        {
            Name = "wrong data raises an error and keeps the file",
            Level = "Strict",
            Expect = "a table or no data raises an error, and the old content stays",
            Fix = "Check the data with luaL_checklstring(L, 2, &Size) before you open the file. Do not convert other values with luaL_tolstring",
            Run = Filesystem.KeepsOnBadData,
        },
    }),
}

return Definition
