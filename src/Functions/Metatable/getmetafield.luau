local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Metatable = require("@finalUNC/Support/Closures/Metatable")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"getmetafield">
type Table = ExecutorTypes.Table

local function Fallback(_: any, Key: any): any
    return Key
end

local Definition: Types.Definition = {
    Name = "getmetafield",
    Category = "Metatable",
    Tier = "Optional",
    Purpose = "Reads one field of the metatable of a value, even when a __metatable field locks it",
    Signature = "getmetafield(Target: any, Field: string): any",
    Cases = {
        {
            Name = "gives the field of a locked metatable",
            Level = "Core",
            Expect = "the result for __index is the same function that the metatable holds",
            Fix = "Call lua_getmetatable(L, 1), push the name and call lua_rawget(L, -2). The Luau global getmetatable returns the lock and not the metatable",
            Run = function(Test: Test)
                local Object: Table = setmetatable({}, {
                    __index = Fallback,
                    __metatable = "locked",
                })

                Test:Equal(
                    Test:Runs("the call for __index", Test.Target, Object, "__index"),
                    Fallback,
                    "the return value for __index"
                )
                Test:Equal(
                    Test:Runs("the call for __metatable", Test.Target, Object, "__metatable"),
                    "locked",
                    "the return value for __metatable"
                )
            end,
        },
        {
            Name = "reads a metatable that the game locked",
            Level = "Core",
            Expect = "after setmetatable of a game script, a field with a random name gives its value",
            Fix = "Read the metatable pointer of the object. A list of the metatables that your own setmetatable got does not have those of the game",
            Run = function(Test: Test)
                local Field: string, Value: string = Values.RandomName(), Values.RandomName()
                local Object = Witness.Game(Test).setmetatable({}, {
                    [Field] = Value,
                    __metatable = "locked",
                })

                Test:Equal(Test:Runs("the call for the field", Test.Target, Object, Field), Value, "the return value")
            end,
        },
        {
            Name = "reads a metatable that is older than the executor",
            Level = "Core",
            Expect = "in the finalUNC lobby, __index of a table that the game locked at its start gives the real table: a new key in it is at once a key of the object",
            Fix = "Read the metatable pointer of the object. A hook on setmetatable starts too late for this table",
            Run = function(Test: Test)
                local Old, Key: string, Value: string = Metatable.OldTable(Test), Values.RandomName(), Test:Random()
                local Index = Test:Type(
                    Test:Runs("the call for __index", Test.Target, Old, "__index"),
                    "table",
                    "the return value for __index"
                )

                Test:Defer(function(): ()
                    Index[Key] = nil
                end)
                Index[Key] = Value
                Test:Equal(Old[Key], Value, "the new key, read from the locked object")
            end,
        },
        {
            Name = "gives nil for a field that is not there",
            Level = "Core",
            Expect = "a metatable without __newindex, and a table without a metatable, both give nil",
            Fix = "lua_getmetatable returns 0 and pushes nothing when there is no metatable. Push nil in that case, or the caller gets its own argument back",
            Run = function(Test: Test)
                local Object: Table = setmetatable({}, { __index = Fallback })

                Test:Equal(
                    Test:Runs("the call for a missing field", Test.Target, Object, "__newindex"),
                    nil,
                    "the return value for a missing field"
                )
                Test:Equal(
                    Test:Runs("the call without a metatable", Test.Target, {}, "__index"),
                    nil,
                    "the return value without a metatable"
                )
            end,
        },
        {
            Name = "keeps the value false",
            Level = "Strict",
            Expect = "a field with the value false gives false and not nil",
            Fix = "Push the value as it is. A test with lua_toboolean treats false like a missing field",
            Run = function(Test: Test)
                local Object: Table = setmetatable({}, { Flag = false })

                Test:Equal(Test:Runs("the call for Flag", Test.Target, Object, "Flag"), false, "the return value")
            end,
        },
        {
            Name = "runs no metamethod",
            Level = "Strict",
            Expect = "a metatable that has its own __index is not asked for a missing field, so the result is nil",
            Fix = "Read the field with lua_rawget. lua_getfield follows the __index of the metatable itself and runs code of the script",
            Run = function(Test: Test)
                local Calls: number = 0
                local Meta: Table = setmetatable({}, {
                    __index = function(): string
                        Calls += 1

                        return "inherited"
                    end,
                })

                Test:Equal(
                    Test:Runs("the call for a missing field", Test.Target, setmetatable({}, Meta), "__newindex"),
                    nil,
                    "the return value"
                )
                Test:Equal(Calls, 0, "how often the __index function of the metatable ran")
            end,
        },
        {
            Name = "reads the metatable of game",
            Level = "Strict",
            Expect = "__index of game is a function of the engine, and it gives the Workspace",
            Fix = "Accept a userdata. luaL_checktype(L, 1, LUA_TTABLE) refuses each Instance, although a Udata has a metatable pointer too",
            Run = function(Test: Test)
                local Index = Test:Type(
                    Test:Runs("the call with game", Test.Target, game, "__index"),
                    "function",
                    "the return value"
                )

                Test:Equal(Index(game, "Workspace"), workspace, "the result of the function for Workspace")
            end,
        },
    },
}

return Definition
