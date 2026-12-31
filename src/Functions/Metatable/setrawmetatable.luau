local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"setrawmetatable">
type Table = ExecutorTypes.Table

local Definition: Types.Definition = {
    Name = "setrawmetatable",
    Category = "Metatable",
    Tier = "Standard",
    Lane = "Hooks",
    Aliases = { "debug.setmetatable" },
    Purpose = "Replaces the metatable of a value, even when a __metatable field locks it",
    Signature = "setrawmetatable<T>(Object: T, Metatable: {[any]: any}): T",
    Cases = {
        {
            Name = "replaces a locked metatable of a table",
            Level = "Core",
            Expect = "the table uses the new metatable, although the old one has a __metatable field",
            Fix = "Call lua_settop(L, 2) and lua_setmetatable(L, 1). The Luau global setmetatable refuses a table with a __metatable field",
            Run = function(Test: Test)
                local Object: Table = setmetatable({}, { __metatable = "locked" })
                local New: Table = {
                    __index = {
                        Answer = 7,
                    },
                }

                Test:Runs("the call with a locked table", Test.Target, Object, New)
                Test:Equal(Object.Answer, 7, "a field that comes from the new metatable")
                Test:True(rawequal(getmetatable(Object), New), "whether getmetatable returns the new metatable")
            end,
        },
        {
            Name = "replaces a metatable that the game locked",
            Level = "Core",
            Expect = "after setmetatable of a game script with a lock, the table uses the new metatable",
            Fix = "Write the metatable pointer of the object. A list of the metatables that your own setmetatable got does not have those of the game",
            Run = function(Test: Test)
                local Key: string, Value: string = Values.RandomName(), Values.RandomName()
                local Object = Witness.Game(Test).setmetatable({}, {
                    __metatable = "locked",
                })

                Test:Runs("the call with a table of the game", Test.Target, Object, {
                    __index = {
                        [Key] = Value,
                    },
                })
                Test:Equal(Object[Key], Value, "a field that comes from the new metatable")
            end,
        },
        {
            Name = "sets the metatable of a userdata",
            Level = "Core",
            Expect = "a userdata from newproxy(false) gets a __call metamethod and can be called",
            Fix = "Accept LUA_TUSERDATA. The Luau global setmetatable accepts only tables, but lua_setmetatable also writes the metatable pointer of a Udata",
            Run = function(Test: Test)
                local Proxy: any = newproxy(false)

                Test:Runs("the call with a userdata", Test.Target, Proxy, {
                    __call = function(_: any, Value: number)
                        return Value * 2
                    end,
                })
                Test:Equal(Test:Runs("a call of the userdata", Proxy, 21), 42, "the result of the __call metamethod")
            end,
        },
        {
            Name = "uses the given table and not a copy",
            Level = "Core",
            Expect = "a change to the metatable after the call changes how the object behaves",
            Fix = "Store the pointer of the given table. Do not clone it, and do not merge its fields into the old metatable",
            Run = function(Test: Test)
                local Object: Table = setmetatable({}, { __metatable = "locked" })
                local New: Table = {}

                Test:Runs("the call with an empty metatable", Test.Target, Object, New)

                New.__index = {
                    Answer = 19,
                }

                Test:Equal(Object.Answer, 19, "a field that comes from the __index that was added after the call")
            end,
        },
        {
            Name = "returns the same object",
            Level = "Strict",
            Expect = "the result is the first argument, for a table and for a userdata",
            Fix = "Finish with lua_settop(L, 1) and return 1. Scripts use the result directly, so no result or a boolean breaks them",
            Run = function(Test: Test)
                local Object: any, Proxy: any = {}, newproxy(false)

                Test:True(rawequal(Test.Target(Object, {}), Object), "whether the result is the given table")
                Test:True(rawequal(Test.Target(Proxy, {}), Proxy), "whether the result is the given userdata")
            end,
        },
        {
            Name = "keeps the lock of the new metatable",
            Level = "Strict",
            Expect = "getmetatable returns the __metatable field of the new metatable",
            Fix = "Do not remove or skip the __metatable field of the given table. It is a normal field that getmetatable reads later",
            Run = function(Test: Test)
                local Object: Table = setmetatable({}, { __metatable = "first" })

                Test.Target(Object, { __metatable = "second" })
                Test:Equal(getmetatable(Object), "second", "the result of getmetatable")
            end,
        },
        {
            Name = "nil removes the metatable or is refused",
            Level = "Strict",
            Expect = "the metatable is gone, or the call raises an error and the old metatable stays",
            Fix = "Accept nil and pass it to lua_setmetatable, which clears the pointer. If you refuse nil, raise an error before you change the object",
            Run = function(Test: Test)
                local Object: Table = setmetatable({}, {
                    __metatable = "locked",
                    __index = {
                        Answer = 3,
                    },
                })

                if Test:Try(Test.Target, Object, nil) then
                    Test:Equal(getmetatable(Object), nil, "the metatable after a call with nil")
                    Test:Equal(Object.Answer, nil, "a field that came from the removed metatable")
                    return
                end

                Test:Note("this executor raises an error for nil. Some executors use nil to remove the metatable")
                Test:Equal(Object.Answer, 3, "a field from the old metatable, after the call was refused")
            end,
        },
        {
            Name = "sets the metatable of strings",
            Level = "Strict",
            Expect = "a string uses the new __index, and the old metatable can be restored",
            Fix = "lua_setmetatable stores the metatable of a string in L->global->mt[LUA_TSTRING]. Accept every type of value",
            Run = function(Test: Test)
                local Get = Test:Need("getrawmetatable")
                local Found: boolean, Original: any = pcall(Get, "")

                if not Found or type(Original) ~= "table" then
                    Test:Skip(
                        "getrawmetatable does not give the metatable of strings, so this check could not restore it"
                    )
                end

                local Key: string = Test:Random()
                local New: Table = table.clone(Original)

                New.__index = function(_: any, Name: any)
                    return Name == Key and 11 or Env.Read(string, Name)
                end

                Test:Defer(function()
                    Test.Target("", Original)
                end)

                local Success: boolean, Result: unknown = pcall(Test.Target, "sample", New)
                local _: boolean, During: unknown = pcall(Env.Index, "sample", Key)
                local Restored: boolean, Problem: unknown = pcall(Test.Target, "", Original)
                local _: boolean, After: unknown = pcall(Env.Index, "sample", Key)

                Test:Equal(Success or Result, true, "whether the call with a string finished without an error")
                Test:Equal(During, 11, "a field of a string while the new metatable is active")
                Test:Equal(
                    Restored or Problem,
                    true,
                    "whether the call that restores the metatable finished without an error"
                )
                Test:Equal(After, nil, "the same field after the old metatable is back")
            end,
        },
        {
            Name = "the game reads a value from the new metatable",
            Level = "Core",
            Expect = "in the finalUNC lobby, a table of a game script with a locked metatable gets a new one with a random text, and the game script reads this text",
            Fix = "Write the metatable pointer of the object in argument 1 with lua_setmetatable. Do not look at __metatable, which only setmetatable respects",
            Run = function(Test: Test)
                local Locked = Test:Type(Judge.Sealed(Test).Locked, "table", "the locked table of the script Vault")

                Judge.CheckEffect(Test, "ChangeMetatable", function(Mark: string): ()
                    Test:Runs("the call with a table of the game", Test.Target, Locked, {
                        __index = { Value = Mark },
                        __metatable = "locked",
                    })
                end, function(): ()
                    Test.Target(Locked, {
                        __index = function(): string
                            return "plain"
                        end,
                        __metatable = "locked",
                    })
                end)
            end,
        },
    },
}

return Definition
