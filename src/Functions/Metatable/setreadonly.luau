local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Metatable = require("@finalUNC/Support/Closures/Metatable")
local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"setreadonly">
type Table = ExecutorTypes.Table

local Definition: Types.Definition = {
    Name = "setreadonly",
    Category = "Metatable",
    Tier = "Standard",
    Lane = "Hooks",
    Purpose = "Makes a table read-only or makes it writable again",
    Signature = "setreadonly(Table: {[any]: any}, State: boolean): ()",
    Cases = {
        {
            Name = "true locks the table",
            Level = "Core",
            Expect = "writes to old and new keys fail, and table.isfrozen returns true",
            Fix = "Call lua_setreadonly(L, 1, lua_toboolean(L, 2)). A proxy with __newindex is not enough, because the readonly byte of the LuaTable must change",
            Run = function(Test: Test)
                local Table: Table = { Value = 1 }

                Test:Runs("setreadonly(Table, true)", Test.Target, Table, true)
                Test:False(Reflection.CanWrite(Table, "Value", 2), "whether an old key can be changed")
                Test:False(Reflection.CanWrite(Table, "New", 1), "whether a new key can be added")
                Test:Equal(Table.Value, 1, "the old value after the failed write")
                Test:True(table.isfrozen(Table), "the result of table.isfrozen")
            end,
        },
        {
            Name = "false unlocks a frozen table",
            Level = "Core",
            Expect = "a table from table.freeze can be changed again, and table.isfrozen returns false",
            Fix = "Read argument 2 and pass false to lua_setreadonly. If the result is inverted, or if only true works, check how you read the State argument",
            Run = function(Test: Test)
                local Table = table.freeze({ Value = 1 })

                Test:Runs("setreadonly(Table, false)", Test.Target, Table, false)
                Test:False(table.isfrozen(Table), "the result of table.isfrozen")
                Test:True(Reflection.CanWrite(Table, "Value", 2), "whether the key can be changed")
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

                Test:Runs("setreadonly(Table, false)", Test.Target, Table, false)
                Test:False(Game.table.isfrozen(Table), "the result of table.isfrozen in the game")
                Test:Runs("a write to the table", Env.NewIndex, Table, "Value", Value)
                Test:Equal(Table.Value, Value, "the value after the write")
            end,
        },
        {
            Name = "the game sees the lock",
            Level = "Core",
            Expect = "after true, table.isfrozen of a game script gives true, and rawset of a game script fails",
            Fix = "Set the read-only state of the LuaTable with lua_setreadonly. If your own table library only remembers that the table is locked, the game can still write to it",
            Run = function(Test: Test)
                local Game, Table: Table = Witness.Game(Test), {}

                Test:Runs("setreadonly(Table, true)", Test.Target, Table, true)
                Test:True(Game.table.isfrozen(Table), "the result of table.isfrozen in the game")
                Test:Rejects("rawset of the game", Game.rawset, Table, 1, 1)
            end,
        },
        {
            Name = "unlocks and locks the metatable of game",
            Level = "Core",
            Expect = "the metatable of game is not frozen after false and is frozen after true",
            Fix = "Use lua_setreadonly for each table. The metatable of game has a metamethod cache (bit value 2 in the readonly byte), so readonly &= ~1 leaves it locked",
            Run = function(Test: Test)
                local Meta = Metatable.GameMeta(Test)

                if not table.isfrozen(Meta) then
                    Test:Skip("another script already unlocked the metatable of game")
                end

                Test:Defer(function()
                    if not table.isfrozen(Meta) then
                        table.freeze(Meta)
                    end
                end)

                local Unlocked: boolean, First: unknown = pcall(Test.Target, Meta, false)
                local Open: boolean = not table.isfrozen(Meta)
                local Locked: boolean, Second: unknown = pcall(Test.Target, Meta, true)

                Test:Equal(Unlocked or First, true, "whether the call with false finished without an error")
                Test:True(Open, "whether the metatable is writable after the call with false")
                Test:Equal(Locked or Second, true, "whether the call with true finished without an error")
                Test:True(table.isfrozen(Meta), "whether the metatable is frozen after the call with true")
            end,
        },
        {
            Name = "allows the same state twice",
            Level = "Strict",
            Expect = "a second call with the same state raises no error and changes nothing",
            Fix = "Do not use table.freeze for true, because it raises an error for a frozen table. lua_setreadonly returns at once when the state is already correct",
            Run = function(Test: Test)
                local Table: Table = {}

                Test:Runs("the first call with true", Test.Target, Table, true)
                Test:Runs("the second call with true", Test.Target, Table, true)
                Test:True(table.isfrozen(Table), "the result of table.isfrozen after two calls with true")
                Test:Runs("the first call with false", Test.Target, Table, false)
                Test:Runs("the second call with false", Test.Target, Table, false)
                Test:False(table.isfrozen(Table), "the result of table.isfrozen after two calls with false")
            end,
        },
        {
            Name = "ignores a locked metatable",
            Level = "Strict",
            Expect = "a table whose metatable has a __metatable field can be locked and unlocked",
            Fix = "Do not use table.freeze, because it refuses a table with a __metatable field. lua_setreadonly does not look at the metatable",
            Run = function(Test: Test)
                local Table: Table = setmetatable({}, { __metatable = "locked" })

                Test:Runs("setreadonly(Table, true)", Test.Target, Table, true)
                Test:False(Reflection.CanWrite(Table, "New", 1), "whether a key can be added after the call with true")
                Test:Runs("setreadonly(Table, false)", Test.Target, Table, false)
                Test:True(Reflection.CanWrite(Table, "New", 1), "whether a key can be added after the call with false")
            end,
        },
        {
            Name = "blocks raw writes",
            Level = "Strict",
            Expect = "rawset, table.insert and table.clear fail on the locked table",
            Fix = "Set the read-only state of the LuaTable. A __newindex metamethod does not stop rawset or the table library",
            Run = function(Test: Test)
                local Table: Table = { 5 }

                Test:Runs("setreadonly(Table, true)", Test.Target, Table, true)
                Test:Rejects("rawset on the locked table", rawset, Table, 1, 6)
                Test:Rejects("table.insert on the locked table", table.insert, Table, 6)
                Test:Rejects("table.clear on the locked table", table.clear, Table)
                Test:Same(Table, { 5 }, "the content of the table")
            end,
        },
        {
            Name = "keeps the content and the metamethods correct",
            Level = "Strict",
            Expect = "array values stay, and an object uses the metamethod that was set between unlock and lock",
            Fix = "Never write the readonly byte. luaH_setreadonly also builds or removes the metamethod cache in front of the array part, and a direct write leaves an old cache and a wrong array pointer",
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
                Test:Runs("setreadonly(Meta, false)", Test.Target, Meta, false)
                Test:True(
                    Reflection.CanWrite(Meta, "__index", function()
                        return "new"
                    end),
                    "whether __index can be changed after the unlock"
                )
                Test:Equal(Object.Missing, "new", "the metamethod result while the metatable is unlocked")
                Test:Runs("setreadonly(Meta, true)", Test.Target, Meta, true)
                Test:Equal(Object.Missing, "new", "the metamethod result after the metatable is locked again")
                Test:Equal(table.concat(Meta, " "), "10 20 30", "the array values of the metatable")
            end,
        },
        {
            Name = "a new metamethod works at once",
            Level = "Strict",
            Expect = "after the unlock, a function in __index of the metatable of game answers also for code that already read a property",
            Fix = "Luau keeps the C functions of a frozen metatable for direct access (lua_registeruserdatadirectaccess). If the engine uses that, turn it off for this metatable before you unlock it, because scripts replace __index after setreadonly(Meta, false)",
            Run = function(Test: Test)
                local Meta, Word: string = Metatable.GameMeta(Test), Values.RandomName()
                local Folder, Old = Test:Make("Folder"), rawget(Meta, "__index")
                local WasFrozen: boolean = table.isfrozen(Meta)

                local function Read(): string
                    return Folder.Name
                end

                local function Restore(): ()
                    if rawget(Meta, "__index") ~= Old then
                        Test.Target(Meta, false)
                        rawset(Meta, "__index", Old)
                    end

                    Test.Target(Meta, WasFrozen)
                end

                Read()
                Test:Defer(Restore)
                Test:Runs("setreadonly(Meta, false)", Test.Target, Meta, false)
                rawset(Meta, "__index", function(Object: any, Name: any): any
                    if rawequal(Object, Folder) and Name == "Name" then
                        return Word
                    end

                    return Old(Object, Name)
                end)

                local Name: string = Read()

                Restore()
                Test:Equal(Name, Word, "Folder.Name while __index has the new function")
                Test:Equal(Read(), "Folder", "Folder.Name after the old function is back")
            end,
        },
        {
            Name = "array can grow after the unlock",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "an unlocked metatable grows from 3 to 200 array values, and its first values stay",
            Fix = "Never write the readonly byte. A frozen metatable has its metamethod cache in front of the array part, and only luaH_setreadonly moves the array pointer back. With the old pointer, the next resize frees a wrong address",
            Run = function(Test: Test)
                local Table = table.freeze({ 10, 20, 30, __index = {} })

                Test:Runs("setreadonly(Table, false)", Test.Target, Table, false)

                for Position = 4, 200 do
                    Table[Position] = Position * 10
                end

                for Position = 1, 200 do
                    Test:Equal(Table[Position], Position * 10, `array value {Position}`)
                end
            end,
        },
        {
            Name = "leaves inner tables alone",
            Level = "Strict",
            Expect = "a table inside the locked table can still be changed",
            Fix = "Change only the given table. Do not walk through its values",
            Run = function(Test: Test)
                local Inner: Table = {}
                local Table: Table = { Inner = Inner }

                Test:Runs("setreadonly(Table, true)", Test.Target, Table, true)
                Test:True(table.isfrozen(Table), "whether the outer table is frozen")
                Test:False(table.isfrozen(Inner), "whether the inner table is frozen")
            end,
        },
        {
            Name = "the game reads a value that was written after the unlock",
            Level = "Core",
            Expect = "in the finalUNC lobby, a table that a game script froze before the executor started gets a random text, and the game script reads this text",
            Fix = "Clear the read-only state of the LuaTable with lua_setreadonly. A clone, or a list of the tables that your own table.freeze got, leaves the table of the game locked",
            Run = function(Test: Test)
                Judge.CheckFrozen(Test, function(Table: Table): ()
                    Test.Target(Table, false)
                end)
            end,
        },
    },
}

return Definition
