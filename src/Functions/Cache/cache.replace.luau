local Instances = require("@finalUNC/Support/Instances/Instances")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"cache.replace">

local function NewPair(Test: Test): (Folder, Part, Fire, string)
    local Folder, Old, Name: string = Instances.Family(Test)
    local New = Test:Make("Fire")

    Test:Defer(function()
        pcall(Test.Target, Old, Old)
    end)

    return Folder, Old, New, Name
end

local Definition: Types.Definition = {
    Name = "cache.replace",
    Category = "Cache",
    Tier = "Standard",
    Aliases = { "cachereplace" },
    Purpose = "Makes the engine give another Instance each time that Luau asks for the first one",
    Signature = "cache.replace(Object: Instance, NewObject: Instance): ()",
    Cases = {
        {
            Name = "lookup gives the replacement",
            Level = "Core",
            Expect = "FindFirstChild gives the part before the call, and the Fire object after it",
            Fix = "Write the userdata of argument 2 to the cache table, under the C++ pointer of argument 1. Do not change the pointer in a userdata",
            Run = function(Test: Test)
                local Folder, Old, New, Name: string = NewPair(Test)

                Test:True(Folder:FindFirstChild(Name) == Old, "lookup == part before the call")
                Test:Runs("cache.replace with a Part and a Fire", Test.Target, Old, New)
                Test:True(Folder:FindFirstChild(Name) == New, "lookup == replacement after the call")
                Test:False(Folder:FindFirstChild(Name) == Old, "lookup == part after the call")
            end,
        },
        {
            Name = "each kind of lookup gives the replacement",
            Level = "Strict",
            Expect = "GetChildren, and Parent of a child, also give the replacement",
            Fix = "Change the cache table that pushInstance uses. A hook of FindFirstChild or __index does not reach the other lookups",
            Run = function(Test: Test)
                local Folder, Old, New = NewPair(Test)
                local Child = Test:Make("Folder", {
                    Parent = Old,
                })

                Test:True(Child.Parent == Old, "Parent of the child == part before the call")
                Test:Runs("cache.replace with a Part and a Fire", Test.Target, Old, New)
                Test:True(Folder:GetChildren()[1] == New, "GetChildren()[1] == replacement")
                Test:True(Child.Parent == New, "Parent of the child == replacement")
            end,
        },
        {
            Name = "game tree does not change",
            Level = "Strict",
            Expect = "the replacement still has no parent, and the folder still has one child",
            Fix = "Do not write Parent of the two Instances. This function changes only the cache",
            Run = function(Test: Test)
                local Folder, Old, New, Name: string = NewPair(Test)

                Test:Runs("cache.replace with a Part and a Fire", Test.Target, Old, New)
                Test:True(Folder:FindFirstChild(Name) == New, "lookup == replacement after the call")
                Test:Equal(New.Parent, nil, "Parent of the replacement")
                Test:Equal(#Folder:GetChildren(), 1, "the number of children of the folder")
            end,
        },
        {
            Name = "replacement keeps its own entry",
            Level = "Strict",
            Expect = "a lookup of the second Instance still gives the second Instance",
            Fix = "Write only the entry of argument 1. Do not exchange the two entries",
            Run = function(Test: Test)
                local First, Old, FirstName: string = Instances.Family(Test)
                local Second, New, SecondName: string = Instances.Family(Test)

                Test:Defer(function()
                    pcall(Test.Target, Old, Old)
                    pcall(Test.Target, New, New)
                end)
                Test:Runs("cache.replace with two parts", Test.Target, Old, New)
                Test:True(First:FindFirstChild(FirstName) == New, "lookup of the first part == replacement")
                Test:True(Second:FindFirstChild(SecondName) == New, "lookup of the replacement == replacement")
            end,
        },
        {
            Name = "Instance can replace itself",
            Level = "Strict",
            Expect = "after cache.replace(Part, Part), the lookup gives the part again",
            Fix = "Read both pointers from the arguments and write the entry each time. Do not return early when the arguments are equal",
            Run = function(Test: Test)
                local Folder, Old, New, Name: string = NewPair(Test)

                Test:Runs("cache.replace with a Part and a Fire", Test.Target, Old, New)
                Test:True(Folder:FindFirstChild(Name) == New, "lookup == replacement after the first call")
                Test:Runs("cache.replace with the same Part two times", Test.Target, Old, Old)
                Test:True(Folder:FindFirstChild(Name) == Old, "lookup == part after the second call")
            end,
        },
        {
            Name = "rejects a value that is not an Instance",
            Level = "Strict",
            Expect = "a table, a string or nil as one of the arguments raises an error, and the lookup does not change",
            Fix = "Check the Instance tag of both arguments. If a table goes into the cache, the next lookup gives that table to a game script",
            Run = function(Test: Test)
                local Folder, Old, New, Name: string = NewPair(Test)

                Test:Rejects("cache.replace with nil as argument 1", Test.Target, nil, New)
                Test:Rejects("cache.replace with a table as argument 1", Test.Target, {}, New)
                Test:Rejects("cache.replace with nil as argument 2", Test.Target, Old, nil)
                Test:Rejects("cache.replace with a string as argument 2", Test.Target, Old, "Fire")
                Test:Rejects("cache.replace with a table as argument 2", Test.Target, Old, {})
                Test:True(Folder:FindFirstChild(Name) == Old, "lookup == part after the errors")
            end,
        },
        {
            Name = "rejects other userdata as the first Instance",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "a CFrame as argument 1 raises an error, and the lookup of another Instance does not change",
            Fix = "lua_isuserdata is true for each Roblox type. Compare lua_userdatatag, or the metatable, with those of an Instance before you read the pointer",
            Run = function(Test: Test)
                local Folder, Old, New, Name: string = NewPair(Test)

                Test:Rejects("cache.replace with a CFrame as argument 1", Test.Target, CFrame.new(), New)
                Test:True(Folder:FindFirstChild(Name) == Old, "lookup == part after the errors")
            end,
        },
    },
}

return Definition
