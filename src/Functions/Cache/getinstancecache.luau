local Instances = require("@finalUNC/Support/Instances/Instances")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getinstancecache">

local Definition: Types.Definition = {
    Name = "getinstancecache",
    Category = "Cache",
    Tier = "Optional",
    Aliases = { "get_instance_cache", "getinstancelist" },
    Purpose = "Returns the table that the engine uses as the instance cache",
    Signature = "getinstancecache(): {[any]: Instance}",
    Cases = {
        {
            Name = "gets each new Instance",
            Level = "Core",
            Expect = "a copy that Instance:Clone() makes after the call is a value of the same table, as the same reference",
            Fix = "Push the table that the registry holds under the light userdata key of pushInstance. The engine writes each new reference to it, so a copy of the table or a list of your own misses it",
            Run = function(Test: Test)
                local Cache = Test:Runs("getinstancecache", Test.Target)

                Test:Contains(
                    Cache,
                    Instances.Clone(Test, Test:Make("Part")),
                    "the table from before the copy was made"
                )
            end,
        },
        {
            Name = "each value is an engine object",
            Level = "Strict",
            Expect = "each value is an Instance or another engine Object, such as an EditableImage, and there is at least one value",
            Fix = "Make sure that you read the correct registry key. The registry also holds tables for signals, enums and modules",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local List = Test:Type(Test:Runs("getinstancecache", Test.Target), "table", "the return value")
                local Total: number, Wrong: number = Instances.CountEntries(List)

                Test:Equal(Wrong, 0, `the number of values in {Total} entries that are not engine objects`)
                Test:Contains(List, Part, "the table")
            end,
        },
        {
            Name = "keys are not list positions",
            Level = "Strict",
            Expect = "the key of a part is a pointer value and not a number",
            Fix = "Return the cache table itself, not the array that getinstances makes",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local Key = Test:Contains(Test.Target(), Part, "the table")

                Test:Differs(type(Key), "number", "the type of the key of the part")
            end,
        },
        {
            Name = "each call gives the same table",
            Level = "Strict",
            Expect = "the results of two calls are equal (==)",
            Fix = "Push the registry table and do not copy it. A copy uses memory for each call and does not follow later changes",
            Run = function(Test: Test)
                local First = Test:Type(Test.Target(), "table", "the first result")

                Test:True(First == Test.Target(), "first result == second result")
            end,
        },
        {
            Name = "table follows cache.invalidate",
            Level = "Strict",
            Expect = "a part goes out of the same table when cache.invalidate removes it",
            Fix = "Return the table that cache.invalidate changes. If the part stays, one of the two functions works on a copy or on a wrong table",
            Run = function(Test: Test)
                local Invalidate = Instances.NeedInvalidate(Test)
                local Part = Test:Make("Part")
                local List = Test.Target()

                Test:Contains(List, Part, "the table before cache.invalidate")
                Invalidate(Part)
                Test:Lacks(List, Part, "the table after cache.invalidate")
            end,
        },
    },
}

return Definition
