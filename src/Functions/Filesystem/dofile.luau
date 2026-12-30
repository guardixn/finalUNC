local Assets = require("@finalUNC/Support/Files/Assets")
local Filesystem = require("@finalUNC/Support/Files/Filesystem")
local Proof = require("@finalUNC/Support/Proof/Proof")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"dofile">

local function Count(Key: string, Step: number): string
    return `getgenv().{Key} = (getgenv().{Key} or 0) + {Step}`
end

local function RunFile(Test: Test, Path: string): ()
    local Results = table.pack(Test:Runs("dofile on a correct file", Test.Target, Path))

    if type(Results[1]) == "function" then
        Test:Skip("this dofile returns the file as a function and does not run it. The first check counts that")
    end
end

local function Settle(): ()
    task.wait()
    task.wait()
end

local Definition: Types.Definition = {
    Name = "dofile",
    Category = "Filesystem",
    Tier = "Standard",
    Aliases = { "runfile", "dofileasync" },
    Purpose = "Loads a Luau file from the workspace and runs it",
    Signature = "dofile(Path: string): ()",
    Cases = Proof.AfterEach(Assets.NeedDisk, {
        {
            Name = "runs the file one time",
            Level = "Core",
            Expect = "one call runs the file exactly one time",
            Fix = "After the load, call the closure or resume a thread with it. If the count is 2, the function runs the file once to look for errors and once more to run it",
            Run = function(Test: Test)
                local Key: string, Globals = Filesystem.Key(Test)

                Test:Runs("dofile on a correct file", Test.Target, Filesystem.File(Test, Count(Key, 1), ".lua"))
                Test:Until(function(): unknown
                    return Globals[Key]
                end)
                Settle()
                Test:Equal(Globals[Key], 1, "the number of times that the file ran")
            end,
        },
        {
            Name = "file sees the executor globals",
            Level = "Core",
            Expect = "the file can read a value from getgenv() by its global name",
            Fix = "Run the file in a thread with the global table of the executor. A new thread from the main state of the game has the globals of the game",
            Run = function(Test: Test)
                local From: string, Globals = Filesystem.Key(Test)
                local To: string, Value: string = Filesystem.Key(Test), Test:Random()

                Globals[From] = Value
                RunFile(Test, Filesystem.File(Test, `getgenv().{To} = {From}`, ".lua"))
                Test:Until(function(): unknown
                    return Globals[To]
                end)
                Test:Equal(Globals[To], Value, "the executor global that the file read by its name")
            end,
        },
        {
            Name = "runs again on each call",
            Level = "Strict",
            Expect = "three calls run the file three times",
            Fix = "Do not keep a list of files that already ran. That is the behavior of require",
            Run = function(Test: Test)
                local Key: string, Globals = Filesystem.Key(Test)
                local Path: string = Filesystem.File(Test, Count(Key, 1), ".lua")

                for _ = 1, 3 do
                    RunFile(Test, Path)
                end

                Test:Until(function(): boolean
                    return (Globals[Key] or 0) >= 3
                end)
                Settle()
                Test:Equal(Globals[Key], 3, "the number of times that the file ran")
            end,
        },
        {
            Name = "file with a syntax error does not run",
            Level = "Strict",
            Expect = "if line 2 does not compile, line 1 does not run",
            Fix = "Compile the complete file before you run it. Do not run it line by line, and do not run the part before the error",
            Run = function(Test: Test)
                local Key: string, Globals = Filesystem.Key(Test)
                local Control: string = Filesystem.Key(Test)

                pcall(Test.Target, Filesystem.File(Test, `{Count(Key, 1)}\nlocal = 1`, ".lua"))
                RunFile(Test, Filesystem.File(Test, Count(Control, 1), ".lua"))
                Test:True(
                    Test:Until(function(): unknown
                        return Globals[Control]
                    end),
                    "the correct file ran after the one with the error"
                )
                Settle()
                Test:Equal(Globals[Key], nil, "the number of times that line 1 of the wrong file ran")
            end,
        },
        {
            Name = "file can wait",
            Level = "Strict",
            Expect = "a file that calls task.wait continues after it",
            Fix = "Run the file in a thread that the task scheduler of Roblox can resume. lua_pcall from a C function without a continuation cannot yield",
            Run = function(Test: Test)
                local Key: string, Globals = Filesystem.Key(Test)

                local Path: string = Filesystem.File(Test, `task.wait()\n{Count(Key, 1)}`, ".lua")

                RunFile(Test, Path)
                Test:Until(function(): unknown
                    return Globals[Key]
                end)
                Test:Equal(Globals[Key], 1, "the number of times that the line after task.wait ran")
            end,
        },
        {
            Name = "an error in the file reaches the caller",
            Level = "Strict",
            Expect = "pcall around dofile gets the error of the file",
            Fix = "Call the loaded function on the thread of the caller with lua_call. If you start it on a new thread, the error goes to the console and the script goes on as if the file worked",
            Run = function(Test: Test)
                local Text: string = Test:Random()
                local Problem: unknown = Test:Rejects(
                    "dofile on a file that raises an error",
                    Test.Target,
                    Filesystem.File(Test, `error("{Text}", 0)`, ".lua")
                )

                Test:True(string.find(tostring(Problem), Text, 1, true) ~= nil, "the error has the text of the file")
            end,
        },
        {
            Name = "a missing file raises an error",
            Level = "Strict",
            Expect = "dofile on a path that does not exist raises an error",
            Fix = "Check that the file opened before you compile. An empty text compiles without a problem, so the script never sees that its file is gone",
            Run = function(Test: Test)
                Test:Rejects(
                    "dofile on a missing file",
                    Test.Target,
                    Filesystem.Inside(Filesystem.Folder(Test), "none.lua")
                )
            end,
        },
        {
            Name = "reads the file again on each call",
            Level = "Strict",
            Expect = "after the file changes, the next call runs the new code",
            Fix = "Do not keep the compiled file in a table with the path as the key",
            Run = function(Test: Test)
                local Key: string, Globals = Filesystem.Key(Test)
                local Path: string = Filesystem.File(Test, Count(Key, 1), ".lua")

                RunFile(Test, Path)
                Test:Until(function(): unknown
                    return Globals[Key]
                end)
                Filesystem.Call(Test, "writefile", Path, Count(Key, 10))
                RunFile(Test, Path)
                Test:Until(function(): boolean
                    return Globals[Key] ~= 1
                end)
                Test:Equal(Globals[Key], 11, "1 from the old code plus 10 from the new code")
            end,
        },
    }),
}

return Definition
