local Filters = require("@finalUNC/Support/Closures/Filters")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"ArgCountFilter.new">

local Definition: Types.Definition = {
    Name = "ArgCountFilter.new",
    Category = "Closures",
    Tier = "Optional",
    Purpose = "Makes a call filter that matches when a call has an exact number of arguments",
    Signature = "ArgCountFilter.new(Count: number): ArgCountFilter",
    Cases = {
        {
            Name = "matches the exact number",
            Level = "Core",
            Expect = "with 2, a call with two arguments goes to the hook, and calls with one or three go to the original",
            Fix = "Compare lua_gettop(L) with the count when your C function starts, before you push anything",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("ArgCountFilter.new", Test.Target, 2))

                Filters.Goes(Test, Route, "hook", "two arguments", 1, 2)
                Filters.Goes(Test, Route, "original", "one argument", 1)
                Filters.Goes(Test, Route, "original", "three arguments", 1, 2, 3)
            end,
        },
        {
            Name = "counts nil",
            Level = "Strict",
            Expect = "(1, nil) has two arguments",
            Fix = "Do not stop at the first nil and do not remove nil at the end. lua_gettop counts each slot",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("ArgCountFilter.new", Test.Target, 2))

                Filters.Goes(Test, Route, "hook", "1 and nil", 1, nil)
                Filters.Goes(Test, Route, "hook", "nil and nil", nil, nil)
            end,
        },
        {
            Name = "accepts zero",
            Level = "Strict",
            Expect = "with 0, only a call without arguments goes to the hook",
            Fix = "Allow 0 as the count. It is a normal way to find calls without arguments",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("ArgCountFilter.new", Test.Target, 0))

                Filters.Goes(Test, Route, "hook", "no arguments")
                Filters.Goes(Test, Route, "original", "nil", nil)
            end,
        },
        {
            Name = "counts the object of a method call",
            Level = "Strict",
            Expect = "Object:Method(5) has two arguments, because the object is argument 1",
            Fix = "The instruction NAMECALL puts the object in the first argument slot. Do not subtract it",
            Run = function(Test: Test)
                local Object = Filters.RouteMethods(Test, Test:Runs("ArgCountFilter.new", Test.Target, 2))

                Test:Equal((Object:Method(5)), "hook", "the function that runs for Object:Method(5)")
                Test:Equal((Object:Method()), "original", "the function that runs for Object:Method()")
            end,
        },
        {
            Name = "shows its setting",
            Level = "Strict",
            Expect = "ArgumentCount gives the number of the filter",
            Fix = "Answer this name in __index of the filter object",
            Run = function(Test: Test)
                local Filter = Test:Runs("ArgCountFilter.new", Test.Target, 3)

                Test:Equal(Filter.ArgumentCount, 3, "the property ArgumentCount")
            end,
        },
        {
            Name = "refuses a negative number",
            Level = "Strict",
            Expect = "-1 raises an error",
            Fix = "Check that the count is a whole number of 0 or more when you make the filter",
            Run = function(Test: Test)
                Test:Rejects("ArgCountFilter.new with -1", Test.Target, -1)
            end,
        },
    },
}

return Definition
