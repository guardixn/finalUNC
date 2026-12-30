local Assets = require("@finalUNC/Support/Files/Assets")
local Bytes = require("@finalUNC/Support/Files/Bytes")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"readfileasync">

local Definition: Types.Definition = {
    Name = "readfileasync",
    Category = "Filesystem",
    Tier = "Optional",
    Purpose = "Returns the full content of a file and yields the thread while it reads",
    Signature = "readfileasync(Path: string): string",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "keeps every byte",
            Level = "Core",
            Expect = "525 bytes with zero bytes, byte 26, all line breaks and invalid UTF-8 come back without a change",
            Fix = "Keep the bytes in a std::string or std::vector with a size, read in binary mode, and push them with lua_pushlstring on the Luau thread",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, Filesystem.Binary)
                local Result = Test:Runs("readfileasync on a binary file", Test.Target, Path)

                Bytes.Equal(Test, Result, Filesystem.Binary, "the return value")
            end,
        },
        {
            Name = "missing file raises an error in the caller",
            Level = "Core",
            Expect = "pcall around readfileasync catches an error if the file does not exist",
            Fix = "Send the error to the waiting thread with lua_resumeerror. If the worker only stops, or raises the error in another thread, the script waits forever",
            Run = function(Test: Test)
                Test:Rejects("readfileasync on a file that does not exist", Test.Target, Test:Path(".txt"))
            end,
        },
        {
            Name = "empty file gives an empty string",
            Level = "Strict",
            Expect = "a file with zero bytes gives an empty string, and the thread continues",
            Fix = "Do not use an empty buffer as the sign for not ready yet. Use a separate flag",
            Run = function(Test: Test)
                local Result = Test:Runs("readfileasync on an empty file", Test.Target, Filesystem.File(Test, ""))

                Test:Equal(Result, "", "the return value")
            end,
        },
        {
            Name = "ten reads at the same time do not mix",
            Level = "Strict",
            Expect = "each of ten threads gets the content of its own file",
            Fix = "Keep the thread, the path and the result in one object for each request. One global result or one global waiting thread mixes them",
            Run = function(Test: Test)
                local Folder: string, Results: { unknown }, Finished: number = Filesystem.Folder(Test), {}, 0

                for Index = 1, 10 do
                    Filesystem.Call(Test, "writefile", Filesystem.Inside(Folder, `{Index}.txt`), `content {Index}`)
                end

                for Index = 1, 10 do
                    local Thread: thread = task.spawn(function(): ()
                        Results[Index] = select(2, pcall(Test.Target, Filesystem.Inside(Folder, `{Index}.txt`)))
                        Finished += 1
                    end)

                    Test:Defer(function(): ()
                        pcall(task.cancel, Thread)
                    end)
                end

                Test:Until(function(): boolean
                    return Finished == 10
                end, 5)
                Test:Equal(Finished, 10, "the number of threads that continued")

                for Index = 1, 10 do
                    Test:Equal(Results[Index], `content {Index}`, `the result of thread {Index}`)
                end
            end,
        },
    }),
}

return Definition
