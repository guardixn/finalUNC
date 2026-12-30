local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"makereadonly">
type Table = ExecutorTypes.Table

local Definition: Types.Definition = {
    Name = "makereadonly",
    Category = "Metatable",
    Tier = "Standard",
    Purpose = "Makes a table read-only",
    Signature = "makereadonly(Table: {[any]: any}): ()",
    Cases = {
        {
            Name = "locks the given table",
            Level = "Core",
            Expect = "writes to old and new keys of the given table fail, and the old value stays",
            Fix = "Call lua_setreadonly(L, 1, true) on the argument. A frozen copy as the result leaves the original table writable",
            Run = function(Test: Test)
                local Table: Table = { Value = 1 }

                Test:Runs("the call with a table", Test.Target, Table)
                Test:False(Reflection.CanWrite(Table, "Value", 2), "whether an old key can be changed")
                Test:False(Reflection.CanWrite(Table, "New", 1), "whether a new key can be added")
                Test:Equal(Table.Value, 1, "the value after the failed write")
            end,
        },
        {
            Name = "uses the read-only state of the VM",
            Level = "Core",
            Expect = "table.isfrozen returns true, and rawset fails",
            Fix = "Set the read-only state of the LuaTable. A __newindex metamethod does not stop rawset, and table.isfrozen does not see it",
            Run = function(Test: Test)
                local Table: Table = { Value = 1 }

                Test:Runs("the call with a table", Test.Target, Table)
                Test:True(table.isfrozen(Table), "the result of table.isfrozen")
                Test:Rejects("rawset on the locked table", rawset, Table, "Value", 2)
            end,
        },
        {
            Name = "the game sees the lock",
            Level = "Core",
            Expect = "table.isfrozen of a game script gives true, and rawset of a game script fails",
            Fix = "Set the read-only state of the LuaTable with lua_setreadonly. If your own table library only remembers that the table is locked, the game can still write to it",
            Run = function(Test: Test)
                local Game, Table: Table = Witness.Game(Test), {}

                Test:Runs("the call with a table", Test.Target, Table)
                Test:True(Game.table.isfrozen(Table), "the result of table.isfrozen in the game")
                Test:Rejects("rawset of the game", Game.rawset, Table, 1, 1)
            end,
        },
        {
            Name = "handles a locked metatable",
            Level = "Strict",
            Expect = "a table whose metatable has a __metatable field is locked, or the call raises an error as table.freeze does",
            Fix = "Call lua_setreadonly, which does not look at the metatable. Never return without an error while the table is still writable",
            Run = function(Test: Test)
                local Table: Table = setmetatable({}, { __metatable = "locked" })
                local Success: boolean = pcall(Test.Target, Table)

                if not Success then
                    Test:Note(
                        "this executor refuses a table with a locked metatable. Some executors lock such a table too"
                    )
                end

                Test:Equal(
                    table.isfrozen(Table),
                    Success,
                    "whether the table is frozen, compared with whether the call succeeded"
                )
            end,
        },
        {
            Name = "keeps the content",
            Level = "Strict",
            Expect = "array values, keys and the metamethods are the same after the lock",
            Fix = "Do not write the readonly byte. luaH_setreadonly moves the array part when it adds the metamethod cache, so let it do the work",
            Run = function(Test: Test)
                local Meta: Table = { 10, 20, 30, Key = "text" }
                local Object: Table = setmetatable({}, Meta)

                Meta.__index = Meta
                Test:Runs("the call with a metatable", Test.Target, Meta)
                Test:Equal(table.concat(Meta, " "), "10 20 30", "the array values")
                Test:Equal(Object.Key, "text", "a key that an object reads through __index")
            end,
        },
    },
}

return Definition
