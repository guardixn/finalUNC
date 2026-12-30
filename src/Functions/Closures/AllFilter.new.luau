local Filters = require("@finalUNC/Support/Closures/Filters")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"AllFilter.new">

local Definition: Types.Definition = {
    Name = "AllFilter.new",
    Category = "Closures",
    Tier = "Optional",
    Purpose = "Makes a call filter that matches when every filter in a list matches",
    Signature = "AllFilter.new(Filters: {Filter}?): AllFilter",
    Cases = {
        {
            Name = "needs every filter",
            Level = "Core",
            Expect = 'with "a string" and "two arguments", only a call that fits both goes to the hook',
            Fix = "Evaluate the list in order and stop at the first filter that does not match",
            Run = function(Test: Test)
                local Text = Filters.Make(Test, "TypeFilter.new", 1, "string")
                local Two = Filters.Make(Test, "ArgCountFilter.new", 2)
                local Route = Filters.Route(Test, Test:Runs("AllFilter.new", Test.Target, { Text, Two }))

                Filters.Goes(Test, Route, "hook", "a string and a second argument", "x", 1)
                Filters.Goes(Test, Route, "original", "one string", "x")
                Filters.Goes(Test, Route, "original", "two numbers", 1, 2)
            end,
        },
        {
            Name = "matches everything without filters",
            Level = "Strict",
            Expect = "an empty list sends every call to the hook",
            Fix = "Start with true and change it only when a filter does not match",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("AllFilter.new with an empty list", Test.Target, {}))

                Filters.Goes(Test, Route, "hook", "no arguments")
                Filters.Goes(Test, Route, "hook", "one argument", 1)
            end,
        },
        {
            Name = "accepts other lists of filters",
            Level = "Strict",
            Expect = 'AnyFilter in AllFilter works like "(A or B) and C"',
            Fix = "Evaluate each entry through one common function, so a list can hold every filter class",
            Run = function(Test: Test)
                local Text = Filters.Make(Test, "TypeFilter.new", 1, "string")
                local Number = Filters.Make(Test, "TypeFilter.new", 1, "number")
                local One = Filters.Make(Test, "ArgCountFilter.new", 1)
                local Either = Filters.Make(Test, "AnyFilter.new", { Text, Number })
                local Route = Filters.Route(Test, Test:Runs("AllFilter.new", Test.Target, { Either, One }))

                Filters.Goes(Test, Route, "hook", "one string", "x")
                Filters.Goes(Test, Route, "hook", "one number", 5)
                Filters.Goes(Test, Route, "original", "one table", {})
                Filters.Goes(Test, Route, "original", "a string and a number", "x", 5)
            end,
        },
        {
            Name = "shows its list",
            Level = "Strict",
            Expect = "Filters gives a table that contains the filters",
            Fix = "Keep the table in the registry and return it from __index",
            Run = function(Test: Test)
                local Inner = Filters.Make(Test, "ArgCountFilter.new", 0)

                Test:Contains(Test:Runs("AllFilter.new", Test.Target, { Inner }).Filters, Inner, "the property Filters")
            end,
        },
        {
            Name = "a wrong entry never matches",
            Level = "Strict",
            Expect = "a number in the list raises an error, or the filter matches no call",
            Fix = "Check each entry when you get the list. Do not skip an entry that is not a filter, because the hook then gets more calls than the script wants",
            Run = function(Test: Test)
                Filters.NeverMatches(Test, "a list with a number", { 5 })
            end,
        },
    },
}

return Definition
