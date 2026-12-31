local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Judge = require("@finalUNC/Support/Proof/Judge")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"getrawmetatable">
type Table = ExecutorTypes.Table

local Definition: Types.Definition = {
    Name = "getrawmetatable",
    Category = "Metatable",
    Tier = "Standard",
    Aliases = { "debug.getmetatable" },
    Lane = "Hooks",
    Purpose = "Returns the real metatable of a value, even when a __metatable field locks it",
    Signature = "getrawmetatable(Object: any): {[any]: any}?",
    Cases = {
        {
            Name = "returns the locked metatable of a table",
            Level = "Core",
            Expect = "the result is the real metatable, not the value of its __metatable field",
            Fix = "Call lua_getmetatable(L, 1). Do not forward to the Luau global getmetatable, because that global returns the __metatable field",
            Run = function(Test: Test)
                local Meta: Table = { __metatable = "locked" }
                local Result = Test:Runs("the call with a locked table", Test.Target, setmetatable({}, Meta))

                Test:Type(Result, "table", "the return value")
                Test:True(rawequal(Result, Meta), "whether the result is the metatable that setmetatable received")
            end,
        },
        {
            Name = "opens a metatable that the game locked",
            Level = "Core",
            Expect = "after setmetatable of a game script, the result is the real metatable, and a new __index in it works at once",
            Fix = "Read the metatable pointer of the object. A list of the metatables that your own setmetatable got does not have those of the game",
            Run = function(Test: Test)
                local Key: string, Value: string = Values.RandomName(), Values.RandomName()
                local Object = Witness.Game(Test).setmetatable({}, {
                    __metatable = "locked",
                })
                local Meta = Test:Type(
                    Test:Runs("the call with a table of the game", Test.Target, Object),
                    "table",
                    "the return value"
                )

                Meta.__index = {
                    [Key] = Value,
                }
                Test:Equal(Object[Key], Value, "a field that comes from the __index that was added to the result")
            end,
        },
        {
            Name = "returns the locked metatable of a userdata",
            Level = "Core",
            Expect = "a userdata from newproxy(true) with a locked metatable gives its real metatable",
            Fix = "Check the argument with luaL_checkany, not with luaL_checktype(L, 1, LUA_TTABLE). A Udata has its own metatable pointer, and lua_getmetatable reads it",
            Run = function(Test: Test)
                local Proxy: any = newproxy(true)
                local Meta: any = getmetatable(Proxy)

                Meta.__metatable = "locked"

                local Result = Test:Runs("the call with a locked userdata", Test.Target, Proxy)

                Test:Type(Result, "table", "the return value")
                Test:True(rawequal(Result, Meta), "whether the result is the metatable of the userdata")
            end,
        },
        {
            Name = "result is live and not a copy",
            Level = "Core",
            Expect = "a field that is added to the result changes how the object behaves",
            Fix = "Push the LuaTable that the object points to. A clone, or a table that filters the fields, loses every change that the caller makes",
            Run = function(Test: Test)
                local Object: Table = setmetatable({}, { __metatable = "locked" })
                local Meta = Test:Type(Test.Target(Object), "table", "the return value")

                Meta.__index = {
                    Answer = 42,
                }

                Test:Equal(Object.Answer, 42, "a field that comes from the __index that was added to the result")
            end,
        },
        {
            Name = "returns nil without a metatable",
            Level = "Core",
            Expect = "a plain table and newproxy(false) both give nil",
            Fix = "lua_getmetatable returns 0 and pushes nothing when there is no metatable. Push nil in that case, or the function returns its own argument",
            Run = function(Test: Test)
                Test:Equal(
                    Test:Runs("the call with a plain table", Test.Target, {}),
                    nil,
                    "the result for a plain table"
                )
                Test:Equal(
                    Test:Runs("the call with newproxy(false)", Test.Target, newproxy(false)),
                    nil,
                    "the result for newproxy(false)"
                )
            end,
        },
        {
            Name = "returns the metatable of game",
            Level = "Core",
            Expect = "the result has the __index function of the engine, and it gives the Workspace",
            Fix = "An Instance is a userdata with the locked metatable of the engine. Read its metatable pointer and return that table, not an empty one",
            Run = function(Test: Test)
                local Meta = Test:Type(Test:Runs("the call with game", Test.Target, game), "table", "the return value")

                Test:Type(Meta.__index, "function", "the __index field")
                Test:Equal(Meta.__index(game, "Workspace"), workspace, 'the result of __index(game, "Workspace")')
            end,
        },
        {
            Name = "metamethods of game work as functions",
            Level = "Core",
            Expect = "a direct call of __index reads a property and gives a method, and a direct call of __newindex writes a property",
            Fix = "Return the functions of the engine as they are. Aim and ESP scripts save __index and __newindex once and use them for each read and write, so a wrapper must accept each Instance and each key",
            Run = function(Test: Test)
                local Meta = Test:Type(Test:Runs("the call with game", Test.Target, game), "table", "the return value")
                local Index, NewIndex = Meta.__index, Meta.__newindex
                local Before: string, After: string = Test:Random(), Test:Random()
                local Folder = Test:Make("Folder", { Name = Before })

                Test:Equal(
                    Test:Runs('__index(Folder, "Name")', Index, Folder, "Name"),
                    Before,
                    "the name that __index gives"
                )
                Test:Runs('__newindex(Folder, "Name", Value)', NewIndex, Folder, "Name", After)
                Test:Equal(Folder.Name, After, "the name after the call of __newindex")

                local GetService = Test:Type(
                    Test:Runs('__index(game, "GetService")', Index, game, "GetService"),
                    "function",
                    "the method that __index gives"
                )

                Test:Equal(
                    GetService(game, "Players"),
                    game:GetService("Players"),
                    "the result of the method GetService"
                )
            end,
        },
        {
            Name = "ignores a lock with the value false",
            Level = "Strict",
            Expect = "__metatable = false is only a lock, so the real metatable is returned",
            Fix = "Do not read the __metatable field at all. Code that takes a false field as the result, or as a sign of no metatable, fails here",
            Run = function(Test: Test)
                local Meta: Table = { __metatable = false }
                local Result =
                    Test:Runs("the call with a table that is locked with false", Test.Target, setmetatable({}, Meta))

                Test:Type(Result, "table", "the return value")
                Test:True(rawequal(Result, Meta), "whether the result is the real metatable")
            end,
        },
        {
            Name = "keeps the lock in place",
            Level = "Strict",
            Expect = "getmetatable still returns the __metatable value after the call",
            Fix = "Do not remove the __metatable field to read the metatable. The C API function lua_getmetatable does not look at that field",
            Run = function(Test: Test)
                local Object: Table = setmetatable({}, { __metatable = "locked" })

                Test:Type(Test.Target(Object), "table", "the return value")
                Test:Equal(getmetatable(Object), "locked", "the result of getmetatable after the call")
            end,
        },
        {
            Name = "strings give their shared metatable or are refused",
            Level = "Strict",
            Expect = "two different strings give the same table with the string functions, or the call raises an error",
            Fix = "Strings have no metatable pointer. lua_getmetatable reads L->global->mt[LUA_TSTRING] for them. If you accept only a table and a userdata, raise an error for a string and do not return nil",
            Run = function(Test: Test)
                local Success: boolean, First: any = pcall(Test.Target, "first")

                Test:OneOf(
                    Success and typeof(First) or "error",
                    { "table", "error" },
                    "the type of the return value, or error if the call was refused"
                )

                if not Success then
                    Test:Note(
                        "this executor refuses a string. Some executors return the metatable that all strings share"
                    )
                    return
                end

                Test:True(rawequal(First, (Test.Target("second"))), "whether two strings give the same metatable")

                if type(First.__index) == "table" then
                    Test:Equal(First.__index.rep, ("").rep, "the rep function in __index")
                end
            end,
        },
        {
            Name = "the game reads a value from the changed metatable",
            Level = "Core",
            Expect = "in the finalUNC lobby, a new __index in the locked metatable of a game table gives a random text, and the game script reads this text",
            Fix = "Return the metatable of the object itself. A change of a copy, or of a table that you made, never reaches the script of the game",
            Run = function(Test: Test)
                local Locked: any =
                    Test:Type(Judge.Sealed(Test).Locked, "table", "the locked table of the script Vault")
                local Meta: any =
                    Test:Type(Test:Runs("the call with the table", Test.Target, Locked), "table", "the return value")
                local Old: unknown = rawget(Meta, "__index")

                Judge.CheckEffect(Test, "ChangeMetatable", function(Mark: string): ()
                    Test:Runs("a write to the metatable", Env.NewIndex, Meta, "__index", { Value = Mark })
                end, function(): ()
                    Meta.__index = Old
                end)
            end,
        },
        {
            Name = "opens the metatables of other Roblox types",
            Level = "Strict",
            Expect = "a signal and an Enum give a table with the field __index or __namecall, and all Instances share one metatable",
            Fix = "Read the metatable pointer of each userdata. Do not check if the argument is an Instance",
            Run = function(Test: Test)
                local Values: { [string]: unknown } = {
                    ["a signal"] = game.ChildAdded,
                    ["Enum.Material"] = Enum.Material,
                }

                for Name: string, v: unknown in Values do
                    local Meta: any =
                        Test:Type(Test:Runs(`the call with {Name}`, Test.Target, v), "table", `the metatable of {Name}`)

                    Test:True(
                        rawget(Meta, "__index") ~= nil or rawget(Meta, "__namecall") ~= nil,
                        `whether the metatable of {Name} has __index or __namecall`
                    )
                end

                Test:Equal(
                    Test.Target(Instance.new("Folder")),
                    Test.Target(game),
                    "the metatable of a new Folder, compared with the one of game"
                )
            end,
        },
    },
}

return Definition
