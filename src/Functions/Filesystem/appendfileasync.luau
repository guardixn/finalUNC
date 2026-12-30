local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"appendfileasync">

local Definition: Types.Definition = {
    Name = "appendfileasync",
    Category = "Filesystem",
    Tier = "Optional",
    Purpose = "Adds a string to the end of a file and yields the thread while it writes",
    Signature = "appendfileasync(Path: string, Data: string): ()",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "adds text at the end",
            Level = "Core",
            Expect = "su plus ccess gives success as soon as the call returns",
            Fix = "Open the file with std::ios::app, and resume the calling thread only after the file is closed",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, "su")

                Test:Runs("appendfileasync on an existing file", Test.Target, Path, "ccess")
                Filesystem.Holds(Test, Path, "success", "the content after the append")
            end,
        },
        {
            Name = "keeps every old and new byte",
            Level = "Core",
            Expect = "525 binary bytes plus the same 525 bytes give exactly 1050 bytes",
            Fix = "Copy the data with its size before you yield, and write it in binary mode. Do not read the old content and write it again",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, Filesystem.Binary, ".bin")

                Test:Runs("appendfileasync with binary data", Test.Target, Path, Filesystem.Binary)
                Filesystem.Holds(Test, Path, `{Filesystem.Binary}{Filesystem.Binary}`, "the content after the append")
            end,
        },
        {
            Name = "keeps the order of 20 appends",
            Level = "Strict",
            Timeout = 20,
            Expect = "20 appends from one thread, one after the other, are all in the file in the same order",
            Fix = "Resume the caller after its own write is finished. If you resume it early, two workers write at the same time and the order changes",
            Run = function(Test: Test)
                local Path: string, Parts: { string } = Filesystem.File(Test, ""), {}

                for Index = 1, 20 do
                    table.insert(Parts, `{Index};`)
                    Test:Runs(`appendfileasync number {Index}`, Test.Target, Path, Parts[Index])
                end

                Filesystem.Holds(Test, Path, table.concat(Parts), "the content after 20 appends")
            end,
        },
        {
            Name = "wrong data raises an error and keeps the file",
            Level = "Strict",
            Expect = "a table or no data raises an error in the calling thread, and the old content stays",
            Fix = "Check all arguments with luaL_checklstring before you start the worker. A worker thread cannot raise a Luau error",
            Run = Filesystem.KeepsOnBadData,
        },
    }),
}

return Definition
