local Instances = require("@finalUNC/Support/Instances/Instances")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"cache.invalidate">

local Definition: Types.Definition = {
    Name = "cache.invalidate",
    Category = "Cache",
    Tier = "Standard",
    Aliases = { "cacheinvalidate" },
    Purpose = "Removes an Instance from the instance cache, so the next lookup makes a new reference",
    Signature = "cache.invalidate(Object: Instance): ()",
    Cases = {
        {
            Name = "next lookup gives a new reference",
            Level = "Core",
            Expect = "FindFirstChild gives the old reference before the call, and a different one (==) after it",
            Fix = "Set the cache entry to nil. The key is a light userdata with the C++ pointer that is stored in the userdata, not the userdata itself",
            Run = function(Test: Test)
                local Folder, Child, Name: string = Instances.Family(Test)

                Test:True(Folder:FindFirstChild(Name) == Child, "lookup == old reference before the call")
                Test:Runs("cache.invalidate with a Part", Test.Target, Child)

                local New = Test:Type(Folder:FindFirstChild(Name), "Instance", "the lookup after the call")

                Test:False(New == Child, "lookup == old reference after the call")
            end,
        },
        {
            Name = "old and new reference are the same object",
            Level = "Core",
            Expect = "a name that you set through one reference is visible through the other one",
            Fix = "Change only the cache table. Do not destroy or copy the Instance, and do not clear the pointer in the old userdata",
            Run = function(Test: Test)
                local Folder, Child, Name: string = Instances.Family(Test)

                Test:Runs("cache.invalidate with a Part", Test.Target, Child)

                local New = Test:Type(Folder:FindFirstChild(Name), "Instance", "the lookup after the call")
                local First: string, Second: string = Test:Random(), Test:Random()

                Test:False(New == Child, "lookup == old reference after the call")
                New.Name = First
                Test:Equal(Child.Name, First, "the name through the old reference")
                Child.Name = Second
                Test:Equal(New.Name, Second, "the name through the new reference")
            end,
        },
        {
            Name = "does not change the Instance",
            Level = "Strict",
            Expect = "the Instance keeps its parent and its child",
            Fix = "Do not call Destroy, Remove or a write to Parent. This function works on the registry of Luau and not on the object",
            Run = function(Test: Test)
                local Folder, Child = Instances.Family(Test)

                Test:Make("Folder", {
                    Parent = Child,
                })
                Test:Runs("cache.invalidate with a Part", Test.Target, Child)
                Test:True(Child.Parent == Folder, "Parent of the Instance == its folder")
                Test:Equal(#Child:GetChildren(), 1, "the number of children of the Instance")
                Test:Equal(#Folder:GetChildren(), 1, "the number of children of the folder")
            end,
        },
        {
            Name = "later lookups are stable",
            Level = "Strict",
            Expect = "two lookups after the call give the same new reference",
            Fix = "Remove the entry one time. The next pushInstance must store the new userdata, so do not turn the cache off for this Instance",
            Run = function(Test: Test)
                local Folder, Child, Name: string = Instances.Family(Test)

                Test:Runs("cache.invalidate with a Part", Test.Target, Child)

                local First, Second = Folder:FindFirstChild(Name), Folder:FindFirstChild(Name)

                Test:Type(First, "Instance", "the first lookup")
                Test:True(First == Second, "first lookup == second lookup")
            end,
        },
        {
            Name = "other Instances stay in the cache",
            Level = "Strict",
            Expect = "the lookup of a second child still gives its old reference",
            Fix = "Remove one key. Do not clear the full table, because that breaks == for each script in the game",
            Run = function(Test: Test)
                local Folder, Child = Instances.Family(Test)
                local Name: string = Test:Random()
                local Other = Test:Make("Part", {
                    Name = Name,
                    Parent = Folder,
                })

                Test:Runs("cache.invalidate with a Part", Test.Target, Child)
                Test:True(Folder:FindFirstChild(Name) == Other, "lookup of the other child == its old reference")
            end,
        },
        {
            Name = "rejects a value that is not an Instance",
            Level = "Strict",
            Expect = "nil, a number, a string and a table each raise an error",
            Fix = "Check the Instance tag of the argument before you read the pointer from lua_touserdata",
            Run = function(Test: Test)
                Test:Rejects("cache.invalidate with nil", Test.Target, nil)
                Test:Rejects("cache.invalidate with a number", Test.Target, 5)
                Test:Rejects("cache.invalidate with a string", Test.Target, "Part")
                Test:Rejects("cache.invalidate with a table", Test.Target, {})
            end,
        },
        {
            Name = "rejects other userdata",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a CFrame and a signal each raise an error",
            Fix = "lua_isuserdata is true for each Roblox type. Compare lua_userdatatag, or the metatable, with those of an Instance before you read the pointer",
            Run = function(Test: Test)
                Test:Rejects("cache.invalidate with a CFrame", Test.Target, CFrame.new())
                Test:Rejects("cache.invalidate with a signal", Test.Target, game:GetService("RunService").Heartbeat)
            end,
        },
    },
}

return Definition
