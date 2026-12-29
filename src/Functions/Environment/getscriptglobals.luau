local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getscriptglobals">

local function ReadGameGlobals(Test: Test): ExecutorTypes.Table
    local Get = Test:Find("getrenv")
    local Success: boolean, Result: any = pcall(function(): unknown
        return Get and Get()
    end)

    return Success and type(Result) == "table" and Result or {}
end

local Definition: Types.Definition = {
    Name = "getscriptglobals",
    Category = "Environment",
    Tier = "Extended",
    Purpose = "Returns a new table with the _G and shared of the current global environment",
    Signature = "getscriptglobals(): {_G: any, shared: any}",
    Cases = {
        {
            Name = "has _G and shared",
            Level = "Core",
            Expect = "_G and shared are the tables of the executor environment or of the game environment",
            Fix = "Read _G and shared from the globals of the calling state (LUA_GLOBALSINDEX) and set both on the new table. Do not put new empty tables there",
            Run = function(Test: Test)
                local Result, Outside = Test:Type(Test.Target(), "table", "the return value"), ReadGameGlobals(Test)

                for _, v: string in { "_G", "shared" } do
                    Test:Type(Result[v], "table", `{v} in the result`)
                    Test:True(
                        rawequal(Result[v], getfenv(0)[v]) or rawequal(Result[v], Outside[v]),
                        `{v} is the table that scripts use`
                    )
                end
            end,
        },
        {
            Name = "gives a new table for each call",
            Level = "Strict",
            Expect = "two calls return two different tables",
            Fix = "Call lua_createtable for each call. Do not return a stored table, because one script can then change the result of all others",
            Run = function(Test: Test)
                local Result = Test:Type(Test.Target(), "table", "the return value")

                Test:False(rawequal(Result, Test.Target()), "both calls give the same table")
            end,
        },
        {
            Name = "has no other globals",
            Level = "Strict",
            Expect = "the result holds only _G and shared, so print is not in it",
            Fix = "Return a small new table with two fields. Do not return the whole globals table",
            Run = function(Test: Test)
                local Result = Test:Type(Test.Target(), "table", "the return value")

                Test:Equal(rawget(Result, "print"), nil, "print in the result")
            end,
        },
    },
}

return Definition
