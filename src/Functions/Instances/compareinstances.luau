local Instances = require("@finalUNC/Support/Instances/Instances")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"compareinstances">

local function NotTrue(Test: Test, What: string, First: any, Second: any): ()
    local Success: boolean, Result: any = pcall(Test.Target, First, Second)

    Test:False(Success and Result, What)
end

local Definition: Types.Definition = {
    Name = "compareinstances",
    Category = "Instances",
    Tier = "Standard",
    Aliases = { "compare_instances" },
    Purpose = "Tells if two references point to the same Instance",
    Signature = "compareinstances(First: Instance, Second: Instance): boolean",
    Cases = {
        {
            Name = "original and clone give true",
            Level = "Core",
            Expect = "an Instance and its cloneref give exactly true, in both argument orders",
            Fix = "Do not use == or lua_rawequal, because they compare the userdata. Read the C++ pointer that is stored in each userdata, compare the pointers, and return the result with lua_pushboolean",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local Clone = Instances.Second(Test, Part)

                Test:True(Test.Target(Part, Clone), "the result for (original, clone)")
                Test:True(Test.Target(Clone, Part), "the result for (clone, original)")
            end,
        },
        {
            Name = "two equal-looking Instances give false",
            Level = "Core",
            Expect = "two different parts with the same name and the same properties give exactly false, also when one of them is a clone",
            Fix = "Compare the object pointers. Do not compare Name, ClassName, GetFullName or property values, and do not return true because one argument is a clone",
            Run = function(Test: Test)
                local First, Second = Test:Make("Part"), Test:Make("Part")
                local Clone = Instances.Second(Test, First)

                Second.Name = First.Name
                Test:False(Test.Target(First, Second), "the result for two different parts")
                Test:False(Test.Target(Clone, Second), "the result for a clone of one part and the other part")
            end,
        },
        {
            Name = "two clones give true",
            Level = "Strict",
            Expect = "two clones of one part give true, although no argument is the original",
            Fix = "Compare only the two pointers. Do not look up one argument in a list of your clones",
            Run = function(Test: Test)
                local Part = Test:Make("Part")

                Test:True(
                    Test.Target(Instances.Second(Test, Part), Instances.Second(Test, Part)),
                    "the result for two clones of one part"
                )
            end,
        },
        {
            Name = "same reference gives true",
            Level = "Strict",
            Expect = "an Instance compared with itself gives exactly true",
            Fix = "Do not treat equal arguments as an error. The two pointers are equal, so the result is true",
            Run = function(Test: Test)
                local Part = Test:Make("Part")

                Test:True(Test.Target(Part, Part), "the result for the same reference")
            end,
        },
        {
            Name = "old and new reference give true after cache.invalidate",
            Level = "Strict",
            Expect = "a reference from before cache.invalidate and a new lookup give true",
            Fix = "Do not search the instance cache for the answer. The old reference is not in the cache any more, but its pointer is still correct",
            Run = function(Test: Test)
                local Invalidate = Instances.NeedInvalidate(Test)
                local Folder, Part, Name: string = Instances.Family(Test)

                Invalidate(Part)

                local New = Test:Type(Folder:FindFirstChild(Name), "Instance", "the lookup after cache.invalidate")

                Test:True(Test.Target(Part, New), "the result for the old and new reference")
            end,
        },
        {
            Name = "values that are not Instances are never equal Instances",
            Level = "Strict",
            Expect = "an error or false, also when both arguments are the same string or table",
            Fix = "Check that both arguments are Instances before you compare. Raise an argument error if one is not",
            Run = function(Test: Test)
                local Part, Shared: { unknown } = Test:Make("Part"), {}

                NotTrue(Test, "the result for two equal strings", "Part", "Part")
                NotTrue(Test, "the result for the same table two times", Shared, Shared)
                NotTrue(Test, "the result for nil and nil", nil, nil)
                NotTrue(Test, "the result for a part and nil", Part, nil)
                NotTrue(Test, "the result for nil and a part", nil, Part)
            end,
        },
        {
            Name = "a table raises an error",
            Level = "Strict",
            Expect = "two tables, and a part with a table, each raise an error",
            Fix = "Call luaL_checkudata or luaL_argerror for both arguments. A plain false hides that the script passed a wrong value",
            Run = function(Test: Test)
                Test:Rejects("compareinstances with two tables", Test.Target, {}, {})
                Test:Rejects("compareinstances with a part and a table", Test.Target, Test:Make("Part"), {})
            end,
        },
        {
            Name = "other userdata is never an equal Instance",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "an error or false for a CFrame and for a signal, compared with themselves",
            Fix = "lua_isuserdata is true for each Roblox type. Compare lua_userdatatag, or the metatable, with those of an Instance first",
            Run = function(Test: Test)
                local Frame: CFrame, Signal = CFrame.new(1, 2, 3), game:GetService("RunService").Heartbeat

                NotTrue(Test, "the result for the same CFrame two times", Frame, Frame)
                NotTrue(Test, "the result for the same signal two times", Signal, Signal)
            end,
        },
    },
}

return Definition
