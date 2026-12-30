local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"isscriptable">

local Definition: Types.Definition = {
    Name = "isscriptable",
    Category = "Reflection",
    Tier = "Standard",
    Lane = "Properties",
    Purpose = "Says whether Luau can index a property, which means that it does not have the NotScriptable tag",
    Signature = "isscriptable(Object: Object, Property: string): boolean?",
    Cases = {
        {
            Name = "true for normal properties",
            Level = "Core",
            Expect = "Fire.Heat and the inherited Fire.Name give exactly true",
            Fix = "Find the property descriptor in the class descriptor of the Instance, also in its parent classes, and return its scriptable flag",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")

                Test:True(Test:Runs("the call for Heat", Test.Target, Fire, "Heat"), "the return value for Fire.Heat")
                Test:True(Test:Runs("the call for Name", Test.Target, Fire, "Name"), "the return value for Fire.Name")
            end,
        },
        {
            Name = "false for a NotScriptable property",
            Level = "Core",
            Expect = "Fire.size_xml gives exactly false",
            Fix = "Return the flag as it is, not inverted. The property exists, so nil or an error is wrong",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")

                Reflection.Hide(Test, Fire, "size_xml")
                Test:False(
                    Test:Runs("the call for size_xml", Test.Target, Fire, "size_xml"),
                    "the return value for Fire.size_xml"
                )
            end,
        },
        {
            Name = "agrees with the engine for random properties",
            Level = "Core",
            Expect = "for the properties of three random classes, the result is the same as in ReflectionService, which lists what a script can read",
            Fix = "Read the scriptable flag from the property descriptor. A list of known properties always misses some, and an index with pcall is wrong for a property that needs a higher identity",
            Run = function(Test: Test)
                for _, v: Reflection.Member in Reflection.RandomMembers(Test) do
                    Test:Equal(
                        Test:Runs(`the call for {v.Label}`, Test.Target, v.Object, v.Name),
                        v.IsScriptable,
                        `the return value for {v.Label}`
                    )
                end
            end,
        },
        {
            Name = "a property of another class is not true",
            Level = "Strict",
            Expect = "size_xml belongs to Fire. With a Folder, the call does not give true, or it raises an error",
            Fix = "Look the name up in the descriptor of this class and its base classes. A table with all properties of all classes reads the memory of the Folder at the offset of a Fire",
            Run = function(Test: Test)
                local Success: boolean, Result: unknown = pcall(Test.Target, Test:Make("Folder"), "size_xml")

                Test:False(Success and Result == true, "whether the result is true for a property of another class")
            end,
        },
        {
            Name = "nil for a missing property",
            Level = "Strict",
            Expect = "a name that is not a property gives nil, or the call raises an error",
            Fix = "When the descriptor lookup finds nothing, push nil. The value false says that the property exists but is not scriptable",
            Run = function(Test: Test)
                local Success: boolean, Result: unknown = pcall(Test.Target, Test:Make("Fire"), Test:Random())

                Test:Equal(Success and Result ~= nil, false, "whether the call returned a value")
            end,
        },
        {
            Name = "ignores the Hidden tag",
            Level = "Strict",
            Expect = "Part.Position gives true, because it has the Hidden tag but not the NotScriptable tag",
            Fix = "Do not use the Hidden tag. It only removes a property from the Properties window in Studio, and many such properties are normal for scripts",
            Run = function(Test: Test)
                Test:True(Test.Target(Test:Make("Part"), "Position"), "the return value for Part.Position")
            end,
        },
        {
            Name = "ignores the security of the property",
            Level = "Strict",
            Expect = "Instance.DataCost gives true, although it needs a higher identity",
            Fix = "Do not index the property to find out. An index fails at a low identity, but only the scriptable flag of the descriptor counts",
            Run = function(Test: Test)
                Test:True(Test.Target(Test:Make("Folder"), "DataCost"), "the return value for Folder.DataCost")
            end,
        },
        {
            Name = "compares names with case",
            Level = "Strict",
            Expect = "Part.Size gives true and Part.size gives false",
            Fix = "Compare the property name exactly. Both properties exist on a Part, and only the one with a capital letter is scriptable",
            Run = function(Test: Test)
                local Part = Test:Make("Part")

                Reflection.Hide(Test, Part, "size")
                Test:True(Test.Target(Part, "Size"), "the return value for Part.Size")
                Test:False(Test.Target(Part, "size"), "the return value for Part.size")
            end,
        },
        {
            Name = "accepts an Object that is not an Instance",
            Level = "Strict",
            Expect = "an EditableImage gives true for Size and false for IsReplicatedCopy",
            Fix = "Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object",
            Run = function(Test: Test)
                local Image = Reflection.NewImage(Test)

                Reflection.Hide(Test, Image, "IsReplicatedCopy")
                Test:True(Test:Runs("the call for Size", Test.Target, Image, "Size"), "the return value for Size")
                Test:False(
                    Test:Runs("the call for IsReplicatedCopy", Test.Target, Image, "IsReplicatedCopy"),
                    "the return value for IsReplicatedCopy"
                )
            end,
        },
        {
            Name = "a child is not a property",
            Level = "Strict",
            Expect = "the name of a child does not give true",
            Fix = "Do not use pcall and an index as the implementation, because Folder[ChildName] works for children. Look in the class descriptor",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder")
                local Name: string = Test:Random()

                Test:Make("Folder", {
                    Name = Name,
                    Parent = Folder,
                })

                local Success: boolean, Result: unknown = pcall(Test.Target, Folder, Name)

                Test:False(Success and Result == true, "whether the call returned true for the name of a child")
            end,
        },
        {
            Name = "follows setscriptable",
            Level = "Strict",
            Expect = "after each call of setscriptable, the result says whether Fire.heat_xml can be indexed",
            Fix = "Read the flag that setscriptable changes, at each call. Do not use a list that was made from an API dump",
            Run = function(Test: Test)
                local Set = Test:Need("setscriptable")
                local Fire = Test:Make("Fire")

                Reflection.Hide(Test, Fire, "heat_xml")
                Test:Defer(function(): ()
                    Reflection.Restore(Set, Fire, "heat_xml", false)
                end)

                for _, State: boolean in { true, false } do
                    Set(Fire, "heat_xml", State)

                    local Works: boolean = Reflection.CanRead(Fire, "heat_xml")

                    Test:Equal(
                        Test.Target(Fire, "heat_xml"),
                        Works,
                        `the return value after setscriptable with {State}`
                    )
                end
            end,
        },
    },
}

return Definition
