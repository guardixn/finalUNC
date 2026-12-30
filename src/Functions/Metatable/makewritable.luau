local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"makewritable">
type Table = ExecutorTypes.Table

local Definition: Types.Definition = {
    Name = "makewritable",
    Category = "Metatable",
    Tier = "Standard",
    Aliases = { "makewriteable" },
    Purpose = "Makes a read-only table writable again",
    Signature = "makewritable(Table: {[any]: any}): ()",
    Cases = {
        {
            Name = "unlocks the given table",
            Level = "Core",
            Expect = "the frozen table itself can be changed, and table.isfrozen returns false",
            Fix = "Call lua_setreadonly(L, 1, false) on the argument. A clone from table.clone is writable, but the original table stays locked",
            Run = function(Test: Test)
                local Table = table.freeze({ Value = 1 })

                Test:Runs("the call with a frozen table", Test.Target, Table)
                Test:False(table.isfrozen(Table), "the result of table.isfrozen")
                Test:True(Reflection.CanWrite(Table, "Value", 2), "whether a key can be changed")
                Test:Equal(Table.Value, 2, "the value after the write")
            end,
        },
        {
            Name = "unlocks a table that the game froze",
            Level = "Core",
            Expect = "after table.freeze of a game script, the table can be changed, and table.isfrozen of a game script gives false",
            Fix = "Clear the read-only state of the LuaTable with lua_setreadonly. Luau has no function for that, so a list of the tables that your own table.freeze got cannot work",
            Run = function(Test: Test)
                local Game, Value: number = Witness.Game(Test), Values.RandomNumber()
                local Table = Game.table.freeze({ Value = 1 })

                Test:Runs("the call with a frozen table", Test.Target, Table)
                Test:False(Game.table.isfrozen(Table), "the result of table.isfrozen in the game")
                Test:Runs("a write to the table", Env.NewIndex, Table, "Value", Value)
                Test:Equal(Table.Value, Value, "the value after the write")
            end,
        },
        {
            Name = "the game reads a value that was written after the unlock",
            Level = "Core",
            Expect = "in the finalUNC lobby, a table that a game script froze before the executor started gets a random text, and the game script reads this text",
            Fix = "Clear the read-only state of the LuaTable with lua_setreadonly. A clone, or a list of the tables that your own table.freeze got, leaves the table of the game locked",
            Run = function(Test: Test)
                local Frozen = Test:Type(Judge.Sealed(Test).Frozen, "table", "the frozen table of the script Vault")

                Judge.CheckEffect(Test, "WriteFrozen", function(Mark: string): ()
                    Test:Runs("the call with a frozen table of the game", Test.Target, Frozen)
                    Test:Runs("a write to the table", Env.NewIndex, Frozen, "Value", Mark)
                end, function(): ()
                    if not table.isfrozen(Frozen) then
                        Frozen.Value = "plain"
                        table.freeze(Frozen)
                    end
                end)
            end,
        },
        {
            Name = "array can grow after the unlock",
            Level = "Core",
            Expect = "table.insert adds a fourth value, and the first three values stay",
            Fix = "Let lua_setreadonly change the state. A direct write to the readonly byte can leave the array pointer in the wrong place, and the next resize then fails",
            Run = function(Test: Test)
                local Table = table.freeze({ 1, 2, 3 })

                Test:Runs("the call with a frozen array", Test.Target, Table)
                Test:Runs("table.insert after the unlock", table.insert, Table, 4)
                Test:Same(Table, { 1, 2, 3, 4 }, "the content of the array")
            end,
        },
        {
            Name = "unlocks a metatable with metamethods",
            Level = "Strict",
            Expect = "a new __index is used at once, and the array values of the metatable stay",
            Fix = "Do not use readonly &= ~1. A frozen metatable has the values 1 and 2 in that byte, and the cache of old metamethods must be removed by luaH_setreadonly",
            Run = function(Test: Test)
                local Meta = table.freeze({
                    10,
                    20,
                    30,
                    __index = function()
                        return "old"
                    end,
                })
                local Object: Table = setmetatable({}, Meta)

                Test:Equal(Object.Missing, "old", "the metamethod result before the change")
                Test:Runs("the call with a frozen metatable", Test.Target, Meta)
                Test:True(
                    Reflection.CanWrite(Meta, "__index", function()
                        return "new"
                    end),
                    "whether __index can be changed"
                )
                Test:Equal(Object.Missing, "new", "the metamethod result after the change")
                Test:Equal(table.concat(Meta, " "), "10 20 30", "the array values of the metatable")
            end,
        },
        {
            Name = "accepts a writable table",
            Level = "Strict",
            Expect = "a table that is already writable stays writable, and there is no error",
            Fix = "Do not raise an error when the table is not frozen. The function has the same result as setreadonly(Table, false)",
            Run = function(Test: Test)
                local Table: Table = {}

                Test:Runs("the call with a writable table", Test.Target, Table)
                Test:True(Reflection.CanWrite(Table, "New", 1), "whether a key can be added")
            end,
        },
        {
            Name = "ignores a locked metatable",
            Level = "Strict",
            Expect = "a frozen table whose metatable has a __metatable field is unlocked",
            Fix = "Do not check the __metatable field of the metatable. Only the read-only state of the table matters",
            Run = function(Test: Test)
                local Meta: Table = {}
                local Table = table.freeze(setmetatable({}, Meta))

                Meta.__metatable = "locked"
                Test:Runs("the call with a locked metatable", Test.Target, Table)
                Test:False(table.isfrozen(Table), "the result of table.isfrozen")
            end,
        },
    },
}

return Definition
