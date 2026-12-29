local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"get_process_identifier">

local Definition: Types.Definition = {
    Name = "get_process_identifier",
    Category = "Miscellaneous",
    Tier = "Extended",
    Aliases = { "getprocessidentifier", "getpid" },
    Purpose = "Returns the process id that the operating system gave to the game",
    Signature = "get_process_identifier(): number",
    Blind = "No script can read the process id in another way. The checks find a wrong value, but they cannot prove that the number belongs to the game",
    Cases = {
        {
            Name = "returns one process id",
            Level = "Core",
            Expect = "a whole number above 0. A second call and a call from another thread return the same number",
            Fix = "Return the result of GetCurrentProcessId with lua_pushnumber. GetCurrentProcess gives a handle that is always -1, and GetCurrentThreadId gives another number on another system thread",
            Run = function(Test: Test)
                local Id, Other: any = Test:Runs("the call", Test.Target), nil

                Test:Type(Id, "number", "the process id")
                Test:True(Id > 0 and Id < 2 ^ 32, "the process id is above 0 and fits in 32 bits")
                Test:Equal(Id % 1, 0, "the fraction of the process id")
                task.defer(function()
                    Other = Test.Target()
                end)
                Test:Until(function()
                    return Other ~= nil
                end)
                Test:Equal(Other, Id, "the process id from another thread")
                Test:Equal(Test.Target(), Id, "the process id in a later frame")
                Test:Skip(
                    "the number can be a process id, but no script can compare it with the real one. The Task Manager shows it in the column PID"
                )
            end,
        },
        {
            Name = "ignores arguments",
            Level = "Strict",
            Expect = "a call with the number 1 returns the same id",
            Fix = "Do not read the stack. The function has no parameters, so an argument has no meaning",
            Run = function(Test: Test)
                Test:Equal(Test.Target(1), Test.Target(), "the process id from a call with an argument")
            end,
        },
    },
}

return Definition
