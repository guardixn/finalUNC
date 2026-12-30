local Filters = require("@finalUNC/Support/Closures/Filters")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"NamecallFilter.new">

local Definition: Types.Definition = {
    Name = "NamecallFilter.new",
    Category = "Closures",
    Tier = "Optional",
    Purpose = "Makes a call filter that matches when a method with a given name is called",
    Signature = "NamecallFilter.new(Method: string): NamecallFilter",
    Cases = {
        {
            Name = "matches the method",
            Level = "Core",
            Expect = "Object:Kick() goes to the hook, and Object:Destroy() goes to the original",
            Fix = "The instruction NAMECALL puts the method name in L->namecall. Compare that TString with the name of the filter before you call anything",
            Run = function(Test: Test)
                local Object = Filters.RouteMethods(Test, Test:Runs("NamecallFilter.new", Test.Target, "Kick"))

                Test:Equal((Object:Kick()), "hook", "the function that runs for Object:Kick()")
                Test:Equal((Object:Destroy()), "original", "the function that runs for Object:Destroy()")
            end,
        },
        {
            Name = "compares the whole name",
            Level = "Strict",
            Expect = "Object:kick(), Object:KickAll() and Object:Kic() go to the original when the filter has the name Kick",
            Fix = "Compare the full length and the case. Equal Luau strings have one address, so a pointer comparison is enough. strncmp accepts a longer name",
            Run = function(Test: Test)
                local Object = Filters.RouteMethods(Test, Test:Runs("NamecallFilter.new", Test.Target, "Kick"))

                Test:Equal((Object:kick()), "original", "the function that runs for Object:kick()")
                Test:Equal((Object:KickAll()), "original", "the function that runs for Object:KickAll()")
                Test:Equal((Object:Kic()), "original", "the function that runs for Object:Kic()")
            end,
        },
        {
            Name = "ignores the arguments",
            Level = "Strict",
            Expect = 'Object:Destroy("Kick") goes to the original, and Object:Kick("Destroy") goes to the hook',
            Fix = "Read L->namecall and not the arguments of the call",
            Run = function(Test: Test)
                local Object = Filters.RouteMethods(Test, Test:Runs("NamecallFilter.new", Test.Target, "Kick"))

                Test:Equal((Object:Destroy("Kick")), "original", 'the function that runs for Object:Destroy("Kick")')
                Test:Equal((Object:Kick("Destroy")), "hook", 'the function that runs for Object:Kick("Destroy")')
            end,
        },
        {
            Name = "shows its setting",
            Level = "Strict",
            Expect = "NamecallMethod gives the name of the method",
            Fix = "Answer this name in __index of the filter object",
            Run = function(Test: Test)
                local Filter = Test:Runs("NamecallFilter.new", Test.Target, "Kick")

                Test:Equal(Filter.NamecallMethod, "Kick", "the property NamecallMethod")
            end,
        },
        {
            Name = "refuses a value that is not a string",
            Level = "Strict",
            Expect = "a table as the method raises an error",
            Fix = "Check the argument with luaL_checktype(L, 1, LUA_TSTRING)",
            Run = function(Test: Test)
                Test:Rejects("NamecallFilter.new with a table", Test.Target, {})
            end,
        },
    },
}

return Definition
