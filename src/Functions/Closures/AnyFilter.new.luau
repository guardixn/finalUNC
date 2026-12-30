local Filters = require("@finalUNC/Support/Closures/Filters")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"AnyFilter.new">

local Definition: Types.Definition = {
    Name = "AnyFilter.new",
    Category = "Closures",
    Tier = "Optional",
    Purpose = "Makes a call filter that matches when at least one filter in a list matches",
    Signature = "AnyFilter.new(Filters: {Filter}?): AnyFilter",
    Cases = {
        {
            Name = "needs one filter",
            Level = "Core",
            Expect = 'with "a string" and "a number", both go to the hook, and a table goes to the original',
            Fix = "Evaluate the list in order and stop at the first filter that matches",
            Run = function(Test: Test)
                local Text = Filters.Make(Test, "TypeFilter.new", 1, "string")
                local Number = Filters.Make(Test, "TypeFilter.new", 1, "number")
                local Route = Filters.Route(Test, Test:Runs("AnyFilter.new", Test.Target, { Text, Number }))

                Filters.Goes(Test, Route, "hook", "a string", "x")
                Filters.Goes(Test, Route, "hook", "a number", 5)
                Filters.Goes(Test, Route, "original", "a table", {})
            end,
        },
        {
            Name = "matches nothing without filters",
            Level = "Strict",
            Expect = "an empty list sends every call to the original",
            Fix = "Start with false and change it only when a filter matches. This is the opposite of AllFilter",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("AnyFilter.new with an empty list", Test.Target, {}))

                Filters.Goes(Test, Route, "original", "no arguments")
                Filters.Goes(Test, Route, "original", "one argument", 1)
            end,
        },
        {
            Name = "shows its list",
            Level = "Strict",
            Expect = "Filters gives a table that contains the filters",
            Fix = "Keep the table in the registry and return it from __index",
            Run = function(Test: Test)
                local Inner = Filters.Make(Test, "ArgCountFilter.new", 0)

                Test:Contains(Test:Runs("AnyFilter.new", Test.Target, { Inner }).Filters, Inner, "the property Filters")
            end,
        },
        {
            Name = "a wrong entry never matches",
            Level = "Strict",
            Expect = "a number in the list raises an error, or the filter matches no call",
            Fix = 'Check each entry when you get the list, or treat a value that is not a filter as "does not match"',
            Run = function(Test: Test)
                Filters.NeverMatches(Test, "a list with a number", { 5 })
            end,
        },
    },
}

return Definition
