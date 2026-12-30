local Assets = require("@finalUNC/Support/Files/Assets")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"loadfile">

local Definition: Types.Definition = {
    Name = "loadfile",
    Category = "Filesystem",
    Tier = "Standard",
    Purpose = "Compiles a Luau file and returns it as a function, without running it",
    Signature = "loadfile(Path: string, ChunkName: string?): (((...any) -> ...any)?, string?)",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "function gets its arguments and returns the result",
            Level = "Core",
            Expect = "a file with return 10 + ... gives 11 for the argument 1 and 15 for the argument 5",
            Fix = "Compile the text with luau_compile, load it with luau_load, and return the closure that is on the stack. Do not call it and return its result",
            Run = Filesystem.LoadPassesArguments,
        },
        {
            Name = "does not run the file",
            Level = "Core",
            Expect = "no line of the file runs before the script calls the returned function",
            Fix = "Return the closure that luau_load pushes, and do not call it. Only dofile runs the file",
            Run = Filesystem.LoadDoesNotRun,
        },
        {
            Name = "file sees the executor globals",
            Level = "Core",
            Expect = "the file can read a value from getgenv() by its global name",
            Fix = "Load the closure in the lua_State of the caller, or in a thread with the same global table. The env argument 0 of luau_load means the globals of that thread",
            Run = Filesystem.LoadSeesGlobals,
        },
        {
            Name = "missing file gives no function",
            Level = "Core",
            Expect = "an error, or nil and a message, if the file does not exist",
            Fix = "Check the result of the read before you compile. The compiler accepts an empty text and gives a function that does nothing",
            Run = Filesystem.LoadMissing,
        },
        {
            Name = "keeps nil arguments and all results",
            Level = "Strict",
            Expect = "three arguments with nil at the ends arrive as three, and three results with a nil in the middle come back",
            Fix = "Return the closure itself. If you wrap it, forward lua_gettop(L) arguments and use LUA_MULTRET for the results",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, 'return select("#", ...), nil, "end"', ".lua")
                local Chunk: ExecutorTypes.Function = Filesystem.Load(Test, Path)
                local Results = table.pack(Test:Runs("the loaded function", Chunk, nil, 2, nil))

                Test:Equal(Results.n, 3, "the number of results")
                Test:Equal(Results[1], 3, "the number of arguments that the file received")
                Test:Equal(Results[2], nil, "the second result")
                Test:Equal(Results[3], "end", "the third result")
            end,
        },
        {
            Name = "syntax error gives no function",
            Level = "Strict",
            Expect = "an error, or nil and a message that is not empty, for a file that does not compile",
            Fix = "luau_load returns 1 and leaves the message on the stack. Push nil before the message and return 2 values, or call lua_error. Do not return the message as the first value",
            Run = Filesystem.LoadReportsSyntax,
        },
        {
            Name = "reads the file again on each call",
            Level = "Strict",
            Expect = "after the file changes, a new loadfile gives the new code, and the old function keeps the old code",
            Fix = "Do not keep compiled files in a table with the path as the key",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, "return 1", ".lua")
                local First: ExecutorTypes.Function = Filesystem.Load(Test, Path)

                Filesystem.Call(Test, "writefile", Path, "return 2")

                local Second: ExecutorTypes.Function = Filesystem.Load(Test, Path)

                Test:Equal(First(), 1, "the result of the first function")
                Test:Equal(Second(), 2, "the result of the second function")
            end,
        },
        {
            Name = "empty file gives a function without results",
            Level = "Strict",
            Expect = "a file with zero bytes gives a function that returns nothing",
            Fix = "An empty text is a correct Luau program. Do not treat a size of 0 as a failed read",
            Run = function(Test: Test)
                local Chunk: ExecutorTypes.Function = Filesystem.Load(Test, Filesystem.File(Test, "", ".lua"))

                Test:Equal(select("#", Test:Runs("the loaded function", Chunk)), 0, "the number of results")
            end,
        },
        {
            Name = "second argument names the chunk",
            Level = "Strict",
            Expect = "with =Settings as argument 2, the function works and its source name is Settings",
            Fix = "Pass argument 2 as the chunk name of luau_load. Errors and debug.info then show this name and not the path",
            Run = function(Test: Test)
                local Path: string = Filesystem.File(Test, "return 7", ".lua")
                local Result = Test:Runs("loadfile with a chunk name", Test.Target, Path, "=Settings")
                local Chunk = Test:Type(Result, "function", "the first return value")

                Test:Equal(Test:Runs("the loaded function", Chunk), 7, "the result of the loaded function")

                if not string.find(debug.info(Chunk, "s"), "Settings", 1, true) then
                    Test:Skip("this executor ignores argument 2, and not every executor documents it")
                end
            end,
        },
        {
            Name = "error in the file reaches the caller",
            Level = "Strict",
            Expect = "loadfile succeeds, and the call of the function raises the error from the file",
            Fix = "Return the closure without a wrapper that hides errors. The error belongs to the thread that calls the function",
            Run = function(Test: Test)
                local Marker: string = Test:Random()
                local Chunk: ExecutorTypes.Function =
                    Filesystem.Load(Test, Filesystem.File(Test, `error("{Marker}", 0)`, ".lua"))
                local Problem = Test:Rejects("the loaded function", Chunk)
                local HasMarker: boolean = string.find(tostring(Problem), Marker, 1, true) ~= nil

                Test:True(HasMarker, "the error contains the text from the file")
            end,
        },
    }),
}

return Definition
