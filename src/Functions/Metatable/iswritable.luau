local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"iswritable">
type Table = ExecutorTypes.Table

local Definition: Types.Definition = {
    Name = "iswritable",
    Category = "Metatable",
    Tier = "Optional",
    Aliases = { "iswriteable" },
    Purpose = "Says whether a table can be changed",
    Signature = "iswritable(Table: {[any]: any}): boolean",
    Cases = {
        {
            Name = "true for a new table",
            Level = "Core",
            Expect = "a table that nothing locked gives exactly true",
            Fix = "Push the result with lua_pushboolean(L, !lua_getreadonly(L, 1)). If the result is false here, the value is not inverted",
            Run = function(Test: Test)
                Test:True(Test:Runs("the call with a new table", Test.Target, {}), "the return value")
            end,
        },
        {
            Name = "false for a frozen table",
            Level = "Core",
            Expect = "a table from table.freeze gives exactly false",
            Fix = "Read the read-only state of the given LuaTable. It is the same state that table.freeze sets",
            Run = function(Test: Test)
                Test:False(Test:Runs("the call with a frozen table", Test.Target, table.freeze({})), "the return value")
            end,
        },
        {
            Name = "false for a table that the game froze",
            Level = "Core",
            Expect = "after table.freeze of a game script, the table gives exactly false",
            Fix = "Read the byte in the header of the LuaTable. A list of the tables that your own table.freeze got does not have those of the game",
            Run = function(Test: Test)
                local Table = Witness.Game(Test).table.freeze({})

                Test:False(Test:Runs("the call with a table of the game", Test.Target, Table), "the return value")
            end,
        },
        {
            Name = "false for a frozen metatable",
            Level = "Strict",
            Expect = "a frozen table that has a metamethod gives exactly false",
            Fix = "Do not use readonly != 1 as the test. A frozen table with a metamethod cache has the value 3, and that table is read-only too",
            Run = function(Test: Test)
                Test:False(
                    Test:Runs("the call with a frozen metatable", Test.Target, table.freeze({ __index = {} })),
                    "the return value"
                )
            end,
        },
        {
            Name = "does not write to the table",
            Level = "Strict",
            Expect = "the call adds no key and does not run __newindex",
            Fix = "Read the state with lua_getreadonly. Do not try a write, because a write runs __newindex and changes data",
            Run = function(Test: Test)
                local Calls: number = 0
                local Table: Table = setmetatable({}, {
                    __metatable = "locked",
                    __newindex = function()
                        Calls += 1
                    end,
                })

                Test:True(Test.Target(Table), "the return value")
                Test:Equal(Calls, 0, "the number of __newindex calls")
                Test:Equal(next(Table), nil, "the first key of the table after the call")
            end,
        },
        {
            Name = "follows setreadonly",
            Level = "Strict",
            Expect = "after each call of setreadonly, the result is the opposite of the result of table.isfrozen",
            Fix = "Read the state in the LuaTable header at each call. Do not keep a separate list of locked tables",
            Run = function(Test: Test)
                local Set = Test:Need("setreadonly")
                local Table: Table = {}

                Set(Table, true)
                Test:Equal(
                    Test.Target(Table),
                    not table.isfrozen(Table),
                    "the return value after setreadonly(Table, true)"
                )
                Set(Table, false)
                Test:Equal(
                    Test.Target(Table),
                    not table.isfrozen(Table),
                    "the return value after setreadonly(Table, false)"
                )
            end,
        },
    },
}

return Definition
