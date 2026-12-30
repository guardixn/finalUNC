local Types = require("@finalUNC/Types")
local Witness = require("@finalUNC/Support/Proof/Witness")

type Test = Types.TestOf<"hasmetatable">

local Definition: Types.Definition = {
    Name = "hasmetatable",
    Category = "Metatable",
    Tier = "Optional",
    Purpose = "Says whether a value has a metatable",
    Signature = "hasmetatable(Target: any): boolean",
    Cases = {
        {
            Name = "separates tables with and without a metatable",
            Level = "Core",
            Expect = "a plain table gives exactly false, and a table with an empty metatable gives exactly true",
            Fix = "Push the result of lua_getmetatable(L, 1) as a boolean. It is 1 for each metatable, also for an empty one",
            Run = function(Test: Test)
                Test:False(
                    Test:Runs("the call with a plain table", Test.Target, {}),
                    "the return value for a plain table"
                )
                Test:True(
                    Test:Runs("the call with a metatable", Test.Target, setmetatable({}, {})),
                    "the return value for a table with a metatable"
                )
            end,
        },
        {
            Name = "sees a metatable that the game set",
            Level = "Core",
            Expect = "after setmetatable of a game script, the table gives exactly true",
            Fix = "Read the metatable pointer of the object. A list of the tables that your own setmetatable got does not have those of the game",
            Run = function(Test: Test)
                local Object = Witness.Game(Test).setmetatable({}, {})

                Test:True(Test:Runs("the call with a table of the game", Test.Target, Object), "the return value")
            end,
        },
        {
            Name = "ignores the lock",
            Level = "Strict",
            Expect = "a metatable with __metatable = false is still a metatable, so the result is true",
            Fix = "Do not build this on the global getmetatable. It returns the __metatable field, and the value false then looks like no metatable",
            Run = function(Test: Test)
                Test:True(
                    Test:Runs("the call with a locked table", Test.Target, setmetatable({}, { __metatable = false })),
                    "the return value"
                )
            end,
        },
        {
            Name = "works for a userdata",
            Level = "Strict",
            Expect = "game and newproxy(true) give true, and newproxy(false) gives false",
            Fix = "Read the metatable pointer of the Udata with lua_getmetatable. Do not return true for each userdata, because newproxy(false) has no metatable",
            Run = function(Test: Test)
                Test:True(Test:Runs("the call with game", Test.Target, game), "the return value for game")
                Test:True(
                    Test:Runs("the call with newproxy(true)", Test.Target, newproxy(true)),
                    "the return value for newproxy(true)"
                )
                Test:False(
                    Test:Runs("the call with newproxy(false)", Test.Target, newproxy(false)),
                    "the return value for newproxy(false)"
                )
            end,
        },
    },
}

return Definition
