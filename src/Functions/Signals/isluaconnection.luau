local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isluaconnection">

local Definition: Types.Definition = {
    Name = "isluaconnection",
    Category = "Signals",
    Tier = "Optional",
    Aliases = { "is_lua_connection" },
    Purpose = "Tells you if Luau code made a connection",
    Signature = "isluaconnection(Connection: Connection): boolean",
    Cases = {
        {
            Name = "is true for a script connection",
            Level = "Core",
            Expect = "a connection that this script made gives exactly true",
            Fix = "Compare the C++ type of the slot with the type that calls Luau functions, and push a boolean",
            Run = function(Test: Test)
                local Link = Signals.Link(Test)
                local Result = Signals.Call(Test, "isluaconnection on a script connection", Test.Target, Link)

                Test:True(Result, "the result for a script connection")
                Signals.NeedConnections(Test)
            end,
        },
        {
            Name = "is true for a connected C function",
            Level = "Strict",
            Expect = "Connect(print) gives exactly true, because a script called Connect",
            Fix = "Look at the slot, not at the closure. print is a C function, but its slot is a Luau slot",
            Run = function(Test: Test)
                local Link = Signals.Link(Test, print)
                local Result = Signals.Call(Test, "isluaconnection on Connect(print)", Test.Target, Link)

                Test:True(Result, "the result for Connect(print)")
            end,
        },
        {
            Name = "is false for an engine connection",
            Level = "Core",
            Expect = "a connection that C++ code made gives exactly false",
            Fix = "Return false for all other slot types. Do not return true for each valid Connection object",
            Run = function(Test: Test)
                for _, v: ExecutorTypes.Connection in Signals.Engine(Test, Signals.NeedEntry(Test)) do
                    if v.LuaConnection == false then
                        Test:False(Test.Target(v), "the result for an engine connection")
                        return
                    end
                end

                Test:Skip("the engine signals of this game have no C++ connection now")
            end,
        },
    },
}

return Definition
