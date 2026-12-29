local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getscriptglobals">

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
                local GetGame = Test:Find("getrenv")
                local Success: boolean, Outside: any = pcall(GetGame)
                local Result = Test:Type(Test.Target(), "table", "the return value")

                for _, v: string in { "_G", "shared" } do
                    local Known: boolean = rawequal(Result[v], getfenv(0)[v])

                    if not Known and Success and type(Outside) == "table" then
                        Known = rawequal(Result[v], Outside[v])
                    end

                    Test:Type(Result[v], "table", `{v} in the result`)
                    Test:True(Known, `{v} is the table that scripts use`)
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
