local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"isprotected">

local Definition: Types.Definition = {
    Name = "isprotected",
    Category = "Metatable",
    Tier = "Optional",
    Purpose = "Says whether a table has a metatable that is locked with a __metatable field",
    Signature = "isprotected(Table: {[any]: any}): boolean",
    Cases = {
        {
            Name = "true for a locked metatable",
            Level = "Core",
            Expect = "a table whose metatable has a __metatable field gives exactly true, for a string and for a table as the field",
            Fix = "Get the metatable with lua_getmetatable and read the field with lua_rawgetfield. The Luau global getmetatable gives the value of the field, so it cannot show whether the metatable is locked",
            Run = function(Test: Test)
                for _, v in { "locked", {} } do
                    Test:True(
                        Test:Runs("the call with a locked table", Test.Target, setmetatable({}, { __metatable = v })),
                        `the return value for a {type(v)} as the lock`
                    )
                end
            end,
        },
        {
            Name = "sees a lock that the game set",
            Level = "Core",
            Expect = "after setmetatable of a game script, a locked table gives exactly true and an open one gives exactly false",
            Fix = "Read the metatable pointer of the object. A list of the tables that your own setmetatable got does not have those of the game",
            Run = function(Test: Test)
                local Set = Witness.Game(Test).setmetatable

                Test:True(
                    Test:Runs(
                        "the call with a locked table",
                        Test.Target,
                        Set({}, { __metatable = Values.RandomName() })
                    ),
                    "the return value for a locked table"
                )
                Test:False(
                    Test:Runs("the call with an open table", Test.Target, Set({}, {})),
                    "the return value for an open table"
                )
            end,
        },
        {
            Name = "false without a lock",
            Level = "Core",
            Expect = "a plain table and a table with an open metatable both give exactly false",
            Fix = "Push false, not nil, when there is no metatable or no __metatable field. A metatable alone is not a lock",
            Run = function(Test: Test)
                Test:False(
                    Test:Runs("the call with a plain table", Test.Target, {}),
                    "the return value for a plain table"
                )
                Test:False(
                    Test:Runs("the call with an open metatable", Test.Target, setmetatable({}, { __index = {} })),
                    "the return value for a table with an open metatable"
                )
            end,
        },
        {
            Name = "ignores the read-only state",
            Level = "Strict",
            Expect = "a frozen table without a __metatable field gives exactly false",
            Fix = "Do not look at the readonly byte of the LuaTable. isreadonly answers that question",
            Run = function(Test: Test)
                Test:False(Test:Runs("the call with a frozen table", Test.Target, table.freeze({})), "the return value")
            end,
        },
    },
}

return Definition
