local Filters = require("@finalUNC/Support/Closures/Filters")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"NotFilter.new">

local Definition: Types.Definition = {
    Name = "NotFilter.new",
    Category = "Closures",
    Tier = "Optional",
    Purpose = "Makes a call filter that matches when another filter does not match",
    Signature = "NotFilter.new(Target: Filter): NotFilter",
    Cases = {
        {
            Name = "turns the result around",
            Level = "Core",
            Expect = "a call that the inner filter matches goes to the original, and all other calls go to the hook",
            Fix = "Evaluate the inner filter with the same arguments and return the opposite",
            Run = function(Test: Test)
                local Inner = Filters.Make(Test, "ArgCountFilter.new", 0)
                local Route = Filters.Route(Test, Test:Runs("NotFilter.new", Test.Target, Inner))

                Filters.Goes(Test, Route, "original", "no arguments")
                Filters.Goes(Test, Route, "hook", "one argument", 1)
            end,
        },
        {
            Name = "turns a turned result back",
            Level = "Strict",
            Expect = "NotFilter in NotFilter gives the result of the inner filter",
            Fix = "Accept every filter class as the target, also NotFilter itself",
            Run = function(Test: Test)
                local Inner = Filters.Make(Test, "ArgCountFilter.new", 0)
                local Outer = Test:Runs("NotFilter.new", Test.Target, Test:Runs("NotFilter.new", Test.Target, Inner))
                local Route = Filters.Route(Test, Outer)

                Filters.Goes(Test, Route, "hook", "no arguments")
                Filters.Goes(Test, Route, "original", "one argument", 1)
            end,
        },
        {
            Name = "shows the inner filter",
            Level = "Strict",
            Expect = "Target gives the filter that it turns around",
            Fix = "Hold the inner filter with a reference that the garbage collector sees, and return the same object",
            Run = function(Test: Test)
                local Inner = Filters.Make(Test, "ArgCountFilter.new", 0)

                Test:Equal(Test:Runs("NotFilter.new", Test.Target, Inner).Target, Inner, "the property Target")
            end,
        },
        {
            Name = "a wrong target never matches",
            Level = "Strict",
            Expect = "a table in place of the filter raises an error, or the new filter matches no call",
            Fix = "Check the target when you make the filter. If it is not a filter, the result must not become a match only because you turn it around",
            Run = function(Test: Test)
                Filters.NeverMatches(Test, "a table as the target", {})
            end,
        },
    },
}

return Definition
