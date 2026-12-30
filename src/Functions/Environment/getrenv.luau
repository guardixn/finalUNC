local Environment = require("@finalUNC/Support/Scripts/Environment")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Lobby = require("@finalUNC/Support/Proof/Lobby")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"getrenv">

local Globals: { string } = {
    "Enum",
    "Instance",
    "_G",
    "coroutine",
    "debug",
    "game",
    "getmetatable",
    "math",
    "pcall",
    "print",
    "require",
    "setmetatable",
    "shared",
    "string",
    "table",
    "task",
    "tick",
    "time",
    "typeof",
    "warn",
    "workspace",
    "xpcall",
}

local Definition: Types.Definition = {
    Name = "getrenv",
    Category = "Environment",
    Tier = "Standard",
    Purpose = "Returns the global table that the scripts of the game inherit from",
    Signature = "getrenv(): {[any]: any}",
    Cases = {
        {
            Name = "gives the game globals",
            Level = "Core",
            Expect = "game and workspace in the table are the real ones",
            Fix = "Return the globals table of the main Luau state: global_State.mainthread->gt. A view with __index and __newindex to that table is fine too",
            Run = function(Test: Test)
                local Result = Test:Type(Test.Target(), "table", "the return value")

                Test:Equal(Result.game, game, "game in the table")
                Test:Equal(Result.workspace, workspace, "workspace in the table")
            end,
        },
        {
            Name = "is not the executor table",
            Level = "Core",
            Expect = "the table is a different table from the result of getgenv",
            Fix = "Do not push LUA_GLOBALSINDEX of the executor thread, because that is an environment of the executor. Read gt from the main thread of the game state",
            Run = function(Test: Test)
                local GetShared = Test:Need("getgenv")

                Test:Differs(Test.Target(), GetShared(), "the table")
            end,
        },
        {
            Name = "has the Roblox globals",
            Level = "Core",
            Expect = "the table has the globals that each Roblox script can use, such as Enum, task and require",
            Fix = "Do not build the table by hand. The engine already has a complete one: the gt field of the main thread",
            Run = function(Test: Test)
                local Missing: { string } = {}

                for _, v: string in Globals do
                    if Test.Target()[v] == nil then
                        table.insert(Missing, v)
                    end
                end

                Test:Equal(table.concat(Missing, ", "), "", "the names of the missing globals")
            end,
        },
        {
            Name = "a new value reaches game scripts",
            Level = "Core",
            Expect = "a value that is written to the table is a global in all scripts of the game, and it is not in the own table of one script",
            Fix = "Return the real table that the script threads have as __index. A copy, or the environment of one script, looks correct but changes nothing for the others. If the write itself fails, clear the readonly flag of the table",
            Run = function(Test: Test)
                local IsLobby: boolean = Lobby.Exists()
                local Key: string = IsLobby and "TestbedGlobal" or Values.RandomName()
                local Value: string = IsLobby and Judge.Mark(Test, "SetGlobal") or Values.RandomName()

                local function Write(Global: string?): ()
                    Test.Target()[Key] = Global
                end

                Test:Defer(function(): ()
                    Write(nil)
                end)
                Test:Runs("a write to the table", Write, Value)
                Environment.CheckSharedGlobal(Test, Key, Value)

                if IsLobby then
                    Test:True(Judge.Seen(Test, "SetGlobal"), "the running script Vault reads the new global")
                end
            end,
        },
        {
            Name = "a new value reaches executor code",
            Level = "Strict",
            Expect = "a value that is written to the table is a global in executor scripts too",
            Fix = "Set __index of the executor table to the game table. A copy of the game globals at the start misses each later change",
            Run = function(Test: Test)
                local Key: string, Value: string = Values.RandomName(), Values.RandomName()

                Test:Defer(function()
                    Test.Target()[Key] = nil
                end)

                Test.Target()[Key] = Value
                Test:Equal(Test.Target()[Key], Value, "the value in the next result")
                Test:Equal(getfenv()[Key], Value, "the global in executor code")
            end,
        },
        {
            Name = "has _G and shared of the game",
            Level = "Strict",
            Expect = "_G and shared are the same tables that a game script has",
            Fix = "Do not put new _G and shared tables into the game globals. Put the tables of the executor into the getgenv table instead",
            Run = function(Test: Test)
                local Game = Witness.Game(Test)

                Test:Type(Test.Target()._G, "table", "_G in the table")
                Test:Equal(Test.Target()._G, Game._G, "_G in the table, compared with _G of a game script")
                Test:Equal(
                    Test.Target().shared,
                    Game.shared,
                    "shared in the table, compared with shared of a game script"
                )
            end,
        },
        {
            Name = "keeps the executor _G apart",
            Level = "Strict",
            Expect = "_G in the table is not the _G of the executor",
            Fix = "Set new _G and shared tables in the getgenv table. If executor scripts inherit _G from the game, each game script can read what they store there",
            Run = function(Test: Test)
                Test:Type(Test.Target()._G, "table", "_G in the table")
                Test:Differs(Test.Target()._G, _G, "_G in the table, compared with _G of the executor")
            end,
        },
        {
            Name = "has no executor functions",
            Level = "Strict",
            Expect = "getgenv, getrenv, hookfunction and readfile are not globals of the game",
            Fix = "Register executor functions only in the getgenv table. With lua_setglobal on the main state each game script can find them and detect the executor",
            Run = function(Test: Test)
                local Leaked: { string } = {}

                for _, v: string in { "getgenv", "getrenv", "hookfunction", "readfile" } do
                    if Test.Target()[v] ~= nil then
                        table.insert(Leaked, v)
                    end
                end

                Test:Equal(table.concat(Leaked, ", "), "", "the executor functions in the game globals")
            end,
        },
    },
}

return Definition
