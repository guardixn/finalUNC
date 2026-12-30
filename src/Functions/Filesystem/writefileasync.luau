local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"writefileasync">

local Definition: Types.Definition = {
    Name = "writefileasync",
    Category = "Filesystem",
    Tier = "Optional",
    Purpose = "Writes a string to a file, replaces the old content, and yields the thread while it writes",
    Signature = "writefileasync(Path: string, Data: string): ()",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "file is complete when the call returns",
            Level = "Core",
            Expect = "readfile directly after the call gives all 525 binary bytes",
            Fix = "Resume the calling thread only after the file is closed. Write with the size from luaL_checklstring in binary mode",
            Run = function(Test: Test)
                local Path: string = Filesystem.NewPath(Test, "delfile", ".bin")

                Test:Runs("writefileasync with binary data", Test.Target, Path, Filesystem.Binary)
                Filesystem.Holds(Test, Path, Filesystem.Binary, "the content of the file")
            end,
        },
        {
            Name = "replaces longer content",
            Level = "Core",
            Expect = "a file with 200 bytes contains exactly the 5 new bytes after the second write",
            Fix = 'Open the file with std::ios::trunc, CREATE_ALWAYS or "wb"',
            Run = function(Test: Test)
                local Path: string = Filesystem.NewPath(Test, "delfile", ".txt")

                Test:Runs("the first writefileasync", Test.Target, Path, string.rep("A", 200))
                Test:Runs("the second writefileasync", Test.Target, Path, "short")
                Filesystem.Holds(Test, Path, "short", "the content after the second write")
            end,
        },
        {
            Name = "data stays alive during the write",
            Level = "Strict",
            Expect = "1 MiB of data that nothing else refers to is stored correctly while another thread makes garbage",
            Fix = "Copy the bytes into a std::string before you yield, or keep the Luau string alive with lua_ref. The pointer from lua_tolstring is not valid after the garbage collector frees the string",
            Run = function(Test: Test)
                local Path: string, Running: boolean = Filesystem.NewPath(Test, "delfile", ".bin"), true

                Test:Defer(function(): ()
                    Running = false
                end)

                task.spawn(function(): ()
                    while Running do
                        for Index = 1, 50 do
                            string.rep(tostring(Index), 10000)
                        end

                        task.wait()
                    end
                end)

                Test:Runs("writefileasync with 1 MiB", Test.Target, Path, Filesystem.Block(1048576))
                Filesystem.Holds(Test, Path, Filesystem.Block(1048576), "the content of the file")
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
