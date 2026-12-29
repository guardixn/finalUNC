local Filters = require("@finalUNC/Support/Filters")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"InstanceTypeFilter.new">

local Definition: Types.Definition = {
    Name = "InstanceTypeFilter.new",
    Category = "Closures",
    Tier = "Extended",
    Purpose = "Makes a call filter that matches when one argument is an Instance of a given class",
    Signature = "InstanceTypeFilter.new(Index: number, ClassName: string): InstanceTypeFilter",
    Cases = {
        {
            Name = "matches the class and its subclasses",
            Level = "Core",
            Expect = 'with "BasePart", a Part goes to the hook, and a Folder goes to the original',
            Fix = "Walk the class descriptor of the Instance up to its root, as IsA does. A comparison with ClassName misses the subclasses",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("InstanceTypeFilter.new", Test.Target, 1, "BasePart"))

                Filters.Goes(Test, Route, "hook", "a Part", Test:Make("Part"))
                Filters.Goes(Test, Route, "original", "a Folder", Test:Make("Folder"))
            end,
        },
        {
            Name = "reads the argument at the index",
            Level = "Strict",
            Expect = "with index 2, only the second argument counts",
            Fix = "Index 1 is the first argument. In a hook of __namecall this is the object, and the first real argument has the index 2",
            Run = function(Test: Test)
                local Folder: Folder, Part: Part = Test:Make("Folder"), Test:Make("Part")
                local Route = Filters.Route(Test, Test:Runs("InstanceTypeFilter.new", Test.Target, 2, "Folder"))

                Filters.Goes(Test, Route, "hook", "a Folder as argument 2", Part, Folder)
                Filters.Goes(Test, Route, "original", "a Folder as argument 1", Folder, Part)
            end,
        },
        {
            Name = "never matches other values",
            Level = "Strict",
            Expect = 'nil, the string "Folder", a table with a ClassName and a CFrame go to the original without an error',
            Fix = "Check that the value is a userdata with the tag and the metatable of an Instance before you read a class from it",
            Run = function(Test: Test)
                local Route = Filters.Route(Test, Test:Runs("InstanceTypeFilter.new", Test.Target, 1, "Folder"))
                local Fake: { [string]: any } = {
                    ClassName = "Folder",
                }

                Filters.Goes(Test, Route, "original", "nil", nil)
                Filters.Goes(Test, Route, "original", "the string Folder", "Folder")
                Filters.Goes(Test, Route, "original", "a table with a ClassName", Fake)
                Filters.Goes(Test, Route, "original", "a CFrame", CFrame.new())
            end,
        },
        {
            Name = "an unknown class never matches",
            Level = "Strict",
            Expect = "a class name that does not exist raises an error, or the filter matches no Instance",
            Fix = "Look the name up in the class table of the engine when you make the filter. An error at once shows a typing mistake",
            Run = function(Test: Test)
                local Success: boolean, Filter: any = pcall(Test.Target, 1, "FinalUnknownClass")

                if not Success then
                    Test:Rejects("InstanceTypeFilter.new with an unknown class", Test.Target, 1, "FinalUnknownClass")
                    return
                end

                Filters.Goes(Test, Filters.Route(Test, Filter), "original", "a Folder", Test:Make("Folder"))
            end,
        },
        {
            Name = "shows its settings",
            Level = "Strict",
            Expect = "ArgumentIndex and InstanceType give the values of the filter",
            Fix = "Answer these names in __index of the filter object",
            Run = function(Test: Test)
                local Filter = Test:Runs("InstanceTypeFilter.new", Test.Target, 2, "Folder")

                Test:Equal(Filter.ArgumentIndex, 2, "the property ArgumentIndex")
                Test:Equal(Filter.InstanceType, "Folder", "the property InstanceType")
            end,
        },
        {
            Name = "refuses the index 0",
            Level = "Strict",
            Expect = "an index below 1 raises an error",
            Fix = "Check that the index is a whole number above 0 when you make the filter",
            Run = function(Test: Test)
                Test:Rejects("InstanceTypeFilter.new with the index 0", Test.Target, 0, "Folder")
            end,
        },
    },
}

return Definition
