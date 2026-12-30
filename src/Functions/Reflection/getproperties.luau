local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getproperties">

local Definition: Types.Definition = {
    Name = "getproperties",
    Category = "Reflection",
    Tier = "Extended",
    Lane = "Properties",
    Purpose = "Returns the readable properties of an Instance with their current values",
    Signature = "getproperties(Object: Object): {[string]: any}",
    Cases = {
        {
            Name = "returns names and current values",
            Level = "Core",
            Expect = "Name, Size and Transparency of a Part are keys with the current values. A list with these names is also accepted",
            Fix = "Fill a table with Result[Name] = Value for the class and all its parent classes. Most executors document this format, and scripts index the result by name",
            Run = function(Test: Test)
                local Name: string = Test:Random()
                local Part = Test:Make("Part", {
                    Name = Name,
                    Size = Vector3.new(2, 3, 4),
                    Transparency = 0.25,
                })
                local Result = Reflection.ReadAll(Test, Part)

                Reflection.NoteNameList(Test, Result)
                Reflection.CheckProperty(Test, Result, "Name", Name)
                Reflection.CheckProperty(Test, Result, "Size", Vector3.new(2, 3, 4))
                Reflection.CheckProperty(Test, Result, "Transparency", 0.25)
            end,
        },
        {
            Name = "works for another class",
            Level = "Core",
            Expect = "a Fire gives its own properties Heat and Size, and the read-only ClassName",
            Fix = "Read the names from the class descriptor of the given Instance. A fixed list of names works for one class only",
            Run = function(Test: Test)
                local Heat: number = Values.RandomNumber(10, 25)
                local Fire = Test:Make("Fire", { Heat = Heat })
                local Result = Reflection.ReadAll(Test, Fire)

                Reflection.CheckProperty(Test, Result, "Heat", Heat)
                Reflection.CheckProperty(Test, Result, "Size", 5)
                Reflection.CheckProperty(Test, Result, "ClassName", "Fire")
            end,
        },
        {
            Name = "keeps values that are false",
            Level = "Strict",
            Expect = "Anchored of a new Part is in the result with the value false",
            Fix = "Test whether the read worked, not whether the value is true. Code such as if Value then loses each false",
            Run = function(Test: Test)
                local Part = Test:Make("Part", { Anchored = false })
                local Result = Test:Type(Test.Target(Part), "table", "the return value")

                Reflection.CheckProperty(Test, Result, "Anchored", false)
            end,
        },
        {
            Name = "leaves out members that are not properties",
            Level = "Strict",
            Expect = "a method, an event and a child are not in the result",
            Fix = "Use only the property descriptors of the class. Function, event and callback descriptors are separate lists, and children are not members",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local Child = Test:Make("Folder", {
                    Name = Test:Random(),
                    Parent = Part,
                })
                local Result = Test:Type(Test.Target(Part), "table", "the return value")

                Test:False(
                    Reflection.HasProperty(Result, "Destroy"),
                    "whether the result has Destroy, which is a method"
                )
                Test:False(
                    Reflection.HasProperty(Result, "Touched"),
                    "whether the result has Touched, which is an event"
                )
                Test:False(Reflection.HasProperty(Result, Child.Name), "whether the result has the name of a child")
            end,
        },
        {
            Name = "accepts an Object that is not an Instance",
            Level = "Strict",
            Expect = "the result for an EditableImage has its Size and its ClassName",
            Fix = "Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object",
            Run = function(Test: Test)
                local Image = Reflection.NewImage(Test)
                local Result = Reflection.ReadAll(Test, Image)

                Reflection.CheckProperty(Test, Result, "Size", Image.Size)
                Reflection.CheckProperty(Test, Result, "ClassName", "EditableImage")
            end,
        },
        {
            Name = "reads the values at each call",
            Level = "Strict",
            Expect = "a second call has the new name, and the first result keeps the old name",
            Fix = "Create a table at each call and read each property again. Do not save the result for an Instance or for a class",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder", { Name = "Before" })
                local First = Test:Type(Test.Target(Folder), "table", "the first return value")

                Reflection.NeedValues(Test, First)
                Folder.Name = "After"

                local Second = Test:Type(Test.Target(Folder), "table", "the second return value")

                Test:Equal(First.Name, "Before", "Name in the first result")
                Test:Equal(Second.Name, "After", "Name in the second result")
            end,
        },
    },
}

return Definition
