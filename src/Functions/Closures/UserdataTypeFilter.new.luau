local Filters: {[string]: any} = Import("Support/Filters")

return {
    Name = "UserdataTypeFilter.new",
    Category = "Closures",
    Tier = "Extended",
    Purpose = "Makes a call filter that matches when one argument is a userdata of the same kind as an example",
    Signature = "UserdataTypeFilter.new(Index: number, Example: userdata): UserdataTypeFilter",
    Cases = {
        {
            Name = "matches the kind of the example",
            Level = "Core",
            Expect = "with a CFrame as the example, another CFrame goes to the hook, and a UDim2 goes to the original",
            Fix = "Keep the userdata tag and the metatable of the example, and compare both with the argument. Do not compare the values",
            Run = function(Test: any)
                local Route: any = Filters.Route(
                    Test,
                    Test:Runs("UserdataTypeFilter.new", Test.Target, 1, CFrame.new())
                )

                Filters.Goes(Test, Route, "hook", "a CFrame with other numbers", CFrame.new(1, 2, 3))
                Filters.Goes(Test, Route, "original", "a UDim2", UDim2.new())
            end
        },
        {
            Name = "never matches other types",
            Level = "Strict",
            Expect = "nil, a number, a string and a table go to the original without an error",
            Fix = "Check for LUA_TUSERDATA first. A table has a metatable too, but no userdata tag",
            Run = function(Test: any)
                local Route: any = Filters.Route(
                    Test,
                    Test:Runs("UserdataTypeFilter.new", Test.Target, 1, CFrame.new())
                )

                for _, v: any in {1, "CFrame", {}} do
                    Filters.Goes(Test, Route, "original", `a {type(v)}`, v)
                end

                Filters.Goes(Test, Route, "original", "nil", nil)
            end
        },
        {
            Name = "all Instances are one kind",
            Level = "Strict",
            Expect = "with a Folder as the example, a Part goes to the hook, and a CFrame goes to the original",
            Fix = "All Instances share one userdata tag and one metatable. Do not add the class to the comparison, because InstanceTypeFilter does that",
            Run = function(Test: any)
                local Route: any = Filters.Route(
                    Test,
                    Test:Runs("UserdataTypeFilter.new", Test.Target, 1, Test:Make("Folder"))
                )

                Filters.Goes(Test, Route, "hook", "a Part", Test:Make("Part"))
                Filters.Goes(Test, Route, "original", "a CFrame", CFrame.new())
            end
        },
        {
            Name = "shows its index",
            Level = "Strict",
            Expect = "ArgumentIndex gives the index of the filter",
            Fix = "Answer this name in __index of the filter object. UserdataType is write-only, because the filter keeps only the kind",
            Run = function(Test: any)
                local Filter: any = Test:Runs("UserdataTypeFilter.new", Test.Target, 2, CFrame.new())

                Test:Equal(Filter.ArgumentIndex, 2, "the property ArgumentIndex")
            end
        },
        {
            Name = "refuses an example that is not a userdata",
            Level = "Strict",
            Expect = "a number and a table as the example raise an error",
            Fix = "Check the example with luaL_checktype(L, 2, LUA_TUSERDATA). A Vector3 is not a userdata in Luau, so it is refused too",
            Run = function(Test: any)
                Test:Rejects("UserdataTypeFilter.new with a number", Test.Target, 1, 5)
                Test:Rejects("UserdataTypeFilter.new with a table", Test.Target, 1, {})
            end
        }
    }
}