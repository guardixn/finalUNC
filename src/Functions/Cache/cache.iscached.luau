local Instances = require("@finalUNC/Support/Instances/Instances")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"cache.iscached">

local function NotTrue(Test: Test, What: string, Value: any): ()
    local Success: boolean, Result: any = pcall(Test.Target, Value)

    Test:False(Success and Result, What)
end

local Definition: Types.Definition = {
    Name = "cache.iscached",
    Category = "Cache",
    Tier = "Standard",
    Aliases = { "iscached", "iscache" },
    Purpose = "Tells if an Instance is in the instance cache",
    Signature = "cache.iscached(Object: Instance): boolean",
    Cases = {
        {
            Name = "follows cache.invalidate",
            Level = "Core",
            Expect = "exactly true before cache.invalidate, and exactly false after it",
            Fix = "Read the real cache table of the engine, the same one that cache.invalidate changes. Do not return a constant",
            Run = function(Test: Test)
                local Invalidate = Instances.NeedInvalidate(Test)
                local Part = Test:Make("Part")

                Test:True(Test.Target(Part), "the result before cache.invalidate")
                Invalidate(Part)
                Test:False(Test.Target(Part), "the result after cache.invalidate")
            end,
        },
        {
            Name = "new Instance is cached",
            Level = "Strict",
            Expect = "exactly true for a part with no parent and for a folder in workspace",
            Fix = "Look up the C++ pointer in the cache table and push true if the value is not nil. The Parent of the Instance has no effect",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local Folder = Test:Make("Folder", {
                    Parent = workspace,
                })

                local Orphan = Test:Runs("cache.iscached with a part that has no parent", Test.Target, Part)
                local Placed = Test:Runs("cache.iscached with a folder in workspace", Test.Target, Folder)

                Test:True(Orphan, "the result for a part with no parent")
                Test:True(Placed, "the result for a folder in workspace")
            end,
        },
        {
            Name = "call does not fill the cache",
            Level = "Strict",
            Expect = "a second call after cache.invalidate still gives false",
            Fix = "Read the table with lua_rawget. pushInstance adds the Instance to the cache again",
            Run = function(Test: Test)
                local Invalidate = Instances.NeedInvalidate(Test)
                local Part = Test:Make("Part")

                Invalidate(Part)
                Test:False(Test.Target(Part), "the result of the first call")
                Test:False(Test.Target(Part), "the result of the second call")
            end,
        },
        {
            Name = "new lookup is cached again",
            Level = "Strict",
            Expect = "true for the new reference from FindFirstChild after cache.invalidate",
            Fix = "Do not keep a list of invalidated Instances. The lookup puts a new entry into the cache, and only the cache has the answer",
            Run = function(Test: Test)
                local Invalidate = Instances.NeedInvalidate(Test)
                local Folder, Child, Name: string = Instances.Family(Test)

                Invalidate(Child)

                local New = Test:Type(Folder:FindFirstChild(Name), "Instance", "the lookup after cache.invalidate")

                Test:True(Test.Target(New), "the result for the new reference")
            end,
        },
        {
            Name = "other Instances stay cached",
            Level = "Strict",
            Expect = "true for a second part after cache.invalidate of the first one",
            Fix = "Look up the pointer of the given Instance. Do not use one flag for all Instances",
            Run = function(Test: Test)
                local Invalidate = Instances.NeedInvalidate(Test)
                local First, Second = Test:Make("Part"), Test:Make("Part")

                Invalidate(First)
                Test:True(Test.Target(Second), "the result for the other part")
                Test:False(Test.Target(First), "the result for the invalidated part")
            end,
        },
        {
            Name = "value that is not an Instance is never cached",
            Level = "Strict",
            Expect = "an error or false for nil, a number, a string and a table",
            Fix = "Check the Instance tag of the argument first, and raise an argument error if it is wrong",
            Run = function(Test: Test)
                NotTrue(Test, "the result for nil", nil)
                NotTrue(Test, "the result for a number", 5)
                NotTrue(Test, "the result for a string", "Part")
                NotTrue(Test, "the result for a table", {})
            end,
        },
    },
}

return Definition
