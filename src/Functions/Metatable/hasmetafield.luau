local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Metatable = require("@finalUNC/Support/Closures/Metatable")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"hasmetafield">
type Table = ExecutorTypes.Table

local Definition: Types.Definition = {
    Name = "hasmetafield",
    Category = "Metatable",
    Tier = "Optional",
    Purpose = "Says whether the metatable of a value has a field",
    Signature = "hasmetafield(Target: any, Field: string): boolean",
    Cases = {
        {
            Name = "separates existing and missing fields",
            Level = "Core",
            Expect = "a locked metatable with __index gives exactly true for __index and exactly false for __newindex",
            Fix = "Read the field with lua_getmetatable and lua_rawget, then push !lua_isnil(L, -1) with lua_pushboolean. Do not return the field itself",
            Run = function(Test: Test)
                local Object: Table = setmetatable({}, {
                    __index = {},
                    __metatable = "locked",
                })

                Test:True(
                    Test:Runs("the call for __index", Test.Target, Object, "__index"),
                    "the return value for __index"
                )
                Test:False(
                    Test:Runs("the call for __newindex", Test.Target, Object, "__newindex"),
                    "the return value for __newindex"
                )
            end,
        },
        {
            Name = "reads a metatable that the game locked",
            Level = "Core",
            Expect = "after setmetatable of a game script, a field with a random name gives true, and another random name gives false",
            Fix = "Read the metatable pointer of the object. A list of the metatables that your own setmetatable got does not have those of the game",
            Run = function(Test: Test)
                local Field: string = Values.RandomName()
                local Object = Witness.Game(Test).setmetatable({}, {
                    [Field] = 1,
                    __metatable = "locked",
                })

                Test:True(
                    Test:Runs("the call for the field", Test.Target, Object, Field),
                    "the return value for the field"
                )
                Test:False(
                    Test:Runs("the call for another name", Test.Target, Object, Values.RandomName()),
                    "the return value for another name"
                )
            end,
        },
        {
            Name = "reads a metatable that is older than the executor",
            Level = "Core",
            Expect = "in the finalUNC lobby, a table that the game locked at its start has __index and has no field with a random name",
            Fix = "Read the metatable pointer of the object. A hook on setmetatable starts too late for this table",
            Run = function(Test: Test)
                local Old = Metatable.OldTable(Test)

                Test:True(
                    Test:Runs("the call for __index", Test.Target, Old, "__index"),
                    "the return value for __index"
                )
                Test:False(
                    Test:Runs("the call for a random name", Test.Target, Old, Values.RandomName()),
                    "the return value for a random name"
                )
            end,
        },
        {
            Name = "false without a metatable",
            Level = "Core",
            Expect = "a plain table gives exactly false, without an error",
            Fix = "Push false when lua_getmetatable returns 0. In that case the stack has no metatable, so lua_rawget reads from the wrong index",
            Run = function(Test: Test)
                Test:False(Test:Runs("the call with a plain table", Test.Target, {}, "__index"), "the return value")
            end,
        },
        {
            Name = "a field with the value false exists",
            Level = "Strict",
            Expect = "the metatable {Flag = false} gives true for Flag",
            Fix = "Compare the type with LUA_TNIL. lua_toboolean gives 0 for a field that holds false, and the field looks missing",
            Run = function(Test: Test)
                Test:True(
                    Test:Runs("the call for Flag", Test.Target, setmetatable({}, { Flag = false }), "Flag"),
                    "the return value"
                )
            end,
        },
        {
            Name = "inherited fields do not count",
            Level = "Strict",
            Expect = "a field that only the __index of the metatable could give is missing",
            Fix = "Use lua_rawget. lua_getfield finds the field through the __index of the metatable, but Luau never uses such a field as a metamethod",
            Run = function(Test: Test)
                local Meta: Table = setmetatable({}, {
                    __index = {
                        __newindex = rawset,
                    },
                })

                Test:False(
                    Test:Runs("the call for __newindex", Test.Target, setmetatable({}, Meta), "__newindex"),
                    "the return value"
                )
            end,
        },
        {
            Name = "works for game",
            Level = "Strict",
            Expect = "game has __namecall and has no field with a random name",
            Fix = "Accept a userdata as argument 1, and read its own metatable. A constant true for each Instance is wrong too",
            Run = function(Test: Test)
                Test:True(
                    Test:Runs("the call for __namecall", Test.Target, game, "__namecall"),
                    "the return value for __namecall"
                )
                Test:False(
                    Test:Runs("the call for a random name", Test.Target, game, Test:Random()),
                    "the return value for a random name"
                )
            end,
        },
    },
}

return Definition
