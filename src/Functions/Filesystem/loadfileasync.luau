local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"loadfileasync">

local Definition: Types.Definition = {
    Name = "loadfileasync",
    Category = "Filesystem",
    Tier = "Optional",
    Purpose = "Does the work of loadfile and yields the thread while it reads the file",
    Signature = "loadfileasync(Path: string): (((...any) -> ...any)?, string?)",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "function gets its arguments and returns the result",
            Level = "Core",
            Expect = "a file with return 10 + ... gives 11 for the argument 1 and 15 for the argument 5",
            Fix = "Read the file on the worker thread, then compile and load it on the Luau thread, and resume the caller with the closure",
            Run = Filesystem.LoadPassesArguments,
        },
        {
            Name = "does not run the file",
            Level = "Core",
            Expect = "no line of the file runs before the script calls the returned function",
            Fix = "Give the closure to the caller. Do not resume a new thread that runs it",
            Run = Filesystem.LoadDoesNotRun,
        },
        {
            Name = "file sees the executor globals",
            Level = "Core",
            Expect = "the file can read a value from getgenv() by its global name",
            Fix = "Load the closure in the thread that called loadfileasync. A scheduler thread has the globals of the game",
            Run = Filesystem.LoadSeesGlobals,
        },
        {
            Name = "missing file gives no function",
            Level = "Core",
            Expect = "an error in the calling thread, or nil, if the file does not exist",
            Fix = "Resume the waiting thread with the error (lua_resumeerror). If the worker only stops, the script waits forever",
            Run = Filesystem.LoadMissing,
        },
        {
            Name = "syntax error gives no function",
            Level = "Strict",
            Expect = "nil and a message that is not empty, or an error, for a file that does not compile",
            Fix = "luau_load returns 1 and leaves the message on the stack. Resume the caller with nil and this message",
            Run = Filesystem.LoadReportsSyntax,
        },
    }),
}

return Definition
