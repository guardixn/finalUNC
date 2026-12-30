local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Metatable = require("@finalUNC/Support/Closures/Metatable")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"isreadonly">
type Table = ExecutorTypes.Table

local Definition: Types.Definition = {
    Name = "isreadonly",
    Category = "Metatable",
    Tier = "Standard",
    Lane = "Hooks",
    Purpose = "Says whether a table is read-only",
    Signature = "isreadonly(Table: {[any]: any}): boolean",
    Cases = {
        {
            Name = "false for a new table",
            Level = "Core",
            Expect = "a table that nothing locked gives exactly false",
            Fix = "Push the result with lua_pushboolean(L, lua_getreadonly(L, 1)). A number such as 0 is a true value in Luau, so push a boolean",
            Run = function(Test: Test)
                Test:False(Test:Runs("the call with a new table", Test.Target, {}), "the return value")
            end,
        },
        {
            Name = "true for a frozen table",
            Level = "Core",
            Expect = "a table from table.freeze gives exactly true",
            Fix = "Read the read-only state of the given LuaTable with lua_getreadonly. It is the same state that table.freeze sets",
            Run = function(Test: Test)
                Test:True(Test:Runs("the call with a frozen table", Test.Target, table.freeze({})), "the return value")
            end,
        },
        {
            Name = "true for a table that the game froze",
            Level = "Core",
            Expect = "after table.freeze of a game script, the table gives exactly true",
            Fix = "Read the byte in the header of the LuaTable. A list of the tables that your own table.freeze got does not have those of the game",
            Run = function(Test: Test)
                local Table = Witness.Game(Test).table.freeze({})

                Test:True(Test:Runs("the call with a table of the game", Test.Target, Table), "the return value")
            end,
        },
        {
            Name = "true for a frozen metatable",
            Level = "Core",
            Expect = "a frozen table that has a metamethod gives exactly true",
            Fix = "Do not compare the readonly byte with 1. A frozen table with a metamethod cache has the value 3, so test for a value that is not zero",
            Run = function(Test: Test)
                Test:True(
                    Test:Runs("the call with a frozen metatable", Test.Target, table.freeze({ __index = {} })),
                    "the return value"
                )
            end,
        },
        {
            Name = "agrees with table.isfrozen for game",
            Level = "Strict",
            Expect = "the result for the metatable of game is the same as the result of table.isfrozen, which is normally true",
            Fix = "Read the table that you received. Do not compare it with a list of known tables, and do not return a saved state",
            Run = function(Test: Test)
                local Meta = Metatable.GameMeta(Test)

                Test:Equal(Test.Target(Meta), table.isfrozen(Meta), "the return value for the metatable of game")
            end,
        },
        {
            Name = "does not write to the table",
            Level = "Strict",
            Expect = "the call adds no key and does not run __newindex",
            Fix = "Read the state with lua_getreadonly. Do not try a write to see if it fails, because a write runs __newindex and changes data",
            Run = function(Test: Test)
                local Calls: number = 0
                local Table: Table = setmetatable({}, {
                    __newindex = function()
                        Calls += 1
                    end,
                })

                Test:False(Test.Target(Table), "the return value")
                Test:Equal(Calls, 0, "the number of __newindex calls")
                Test:Equal(next(Table), nil, "the first key of the table after the call")
            end,
        },
        {
            Name = "ignores a locked metatable",
            Level = "Strict",
            Expect = "a writable table whose metatable has a __metatable field gives false",
            Fix = "The __metatable field does not make a table read-only. Read only the state of the table itself",
            Run = function(Test: Test)
                Test:False(Test.Target(setmetatable({}, { __metatable = "locked" })), "the return value")
            end,
        },
        {
            Name = "follows setreadonly",
            Level = "Strict",
            Expect = "after each call of setreadonly, the result is the same as the result of table.isfrozen",
            Fix = "Both functions must use the same state in the LuaTable header. Do not keep a separate list of locked tables",
            Run = function(Test: Test)
                local Set = Test:Need("setreadonly")
                local Table: Table = {}

                Set(Table, true)
                Test:Equal(Test.Target(Table), table.isfrozen(Table), "the return value after setreadonly(Table, true)")
                Set(Table, false)
                Test:Equal(
                    Test.Target(Table),
                    table.isfrozen(Table),
                    "the return value after setreadonly(Table, false)"
                )
            end,
        },
        {
            Name = "refuses a value that is not a table",
            Level = "Strict",
            Expect = "a call with a string raises an error, as table.isfrozen does",
            Fix = "Start with luaL_checktype(L, 1, LUA_TTABLE). Without the check, lua_getreadonly reads memory that is not a table",
            Run = function(Test: Test)
                Test:Rejects("the call with a string", Test.Target, "text")
            end,
        },
    },
}

return Definition
