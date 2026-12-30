local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"gethiddenproperties">

local Definition: Types.Definition = {
    Name = "gethiddenproperties",
    Category = "Reflection",
    Tier = "Optional",
    Lane = "Properties",
    Purpose = "Returns all hidden properties of an Instance with their current values",
    Signature = "gethiddenproperties(Object: Object): {[string]: any}",
    Cases = {
        {
            Name = "returns names and current values",
            Level = "Core",
            Expect = "size_xml and heat_xml of a Fire are keys with the current size and heat. A list with these names is also accepted",
            Fix = "Fill a table with Result[Name] = Value. Most executors document this format. Do not store pairs of the value and the boolean of gethiddenproperty",
            Run = function(Test: Test)
                local Size: number, Heat: number = Values.RandomNumber(6, 20), Values.RandomNumber(10, 25)
                local Fire = Test:Make("Fire", {
                    Size = Size,
                    Heat = Heat,
                })

                Reflection.Hide(Test, Fire, "size_xml")
                Reflection.Hide(Test, Fire, "heat_xml")

                local Result = Reflection.ReadAll(Test, Fire)

                Reflection.NoteNameList(Test, Result)
                Reflection.CheckProperty(Test, Result, "size_xml", Size)
                Reflection.CheckProperty(Test, Result, "heat_xml", Heat)
            end,
        },
        {
            Name = "reads the values from the object itself",
            Level = "Core",
            Expect = "sethiddenproperty writes random numbers to a hidden property of three objects, and the result for a clone of each one has its number. Nothing else in a clone may hold the number, such as an attribute",
            Fix = "Call the getter of each property descriptor on the Instance. Clone copies the value inside the engine, so a list of known names with their visible twins, such as Size for size_xml, does not find it",
            Run = function(Test: Test)
                local Hidden = Reflection.HiddenNumbers()

                Reflection.CheckClones(
                    Test,
                    Reflection.NeedWriter(Test),
                    Hidden,
                    function(Copy: Instance, Value: number): ()
                        Reflection.CheckProperty(Test, Reflection.ReadAll(Test, Copy), Hidden.Name, Value)
                    end
                )
            end,
        },
        {
            Name = "leaves out normal properties",
            Level = "Core",
            Expect = "Size, Heat and Name of a Fire are not in the result, but size_xml is",
            Fix = "Add a property only if the scriptable flag of its descriptor is off. The function getproperties returns the normal ones",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")

                Reflection.Hide(Test, Fire, "size_xml")

                local Result = Reflection.ReadAll(Test, Fire)

                Test:True(Reflection.HasProperty(Result, "size_xml"), "whether the result has size_xml")

                for _, Name: string in { "Size", "Heat", "Name" } do
                    Test:False(
                        Reflection.HasProperty(Result, Name),
                        `whether the result has {Name}, which is a normal property`
                    )
                end
            end,
        },
        {
            Name = "handles a class with inherited properties",
            Level = "Strict",
            Expect = "a Part gives size (from BasePart) and shape (from Part), and there is no error",
            Fix = "Walk through the class descriptor and all its parent classes. Skip a property that has no getter or no Luau type, and continue with the next one",
            Run = function(Test: Test)
                local Part = Test:Make("Part", {
                    Shape = Enum.PartType.Ball,
                    Size = Vector3.new(3, 3, 3),
                })

                Reflection.Hide(Test, Part, "size")
                Reflection.Hide(Test, Part, "shape")

                local Result = Reflection.ReadAll(Test, Part)

                Reflection.CheckProperty(Test, Result, "size", Vector3.new(3, 3, 3))
                Reflection.CheckProperty(Test, Result, "shape", Enum.PartType.Ball)
            end,
        },
        {
            Name = "keeps values that are false",
            Level = "Strict",
            Expect = "NeedsPivotMigration of a new Model is in the result with the value false",
            Fix = "Test whether the read worked, not whether the value is true. Code such as if Value then loses each false",
            Run = function(Test: Test)
                local Model = Test:Make("Model")

                Reflection.Hide(Test, Model, "NeedsPivotMigration")

                local Result = Reflection.ReadAll(Test, Model)

                Reflection.NeedValues(Test, Result)
                Test:Equal(Result.NeedsPivotMigration, false, "the value of NeedsPivotMigration")
            end,
        },
        {
            Name = "accepts an Object that is not an Instance",
            Level = "Strict",
            Expect = "the result for an EditableImage has the hidden property IsReplicatedCopy and not the normal property Size",
            Fix = "Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object",
            Run = function(Test: Test)
                local Result = Reflection.ReadAll(Test, Reflection.NewImage(Test))

                Test:True(Reflection.HasProperty(Result, "IsReplicatedCopy"), "whether the result has IsReplicatedCopy")
                Test:False(Reflection.HasProperty(Result, "Size"), "whether the result has Size")
            end,
        },
        {
            Name = "makes a new table for each call",
            Level = "Strict",
            Expect = "a second call has the new value, and the first result keeps the old value",
            Fix = "Create a table at each call and read each property again. A cached table shows old values or changes under the caller",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire", { Size = 7 })

                Reflection.Hide(Test, Fire, "size_xml")

                local First = Test:Type(Test.Target(Fire), "table", "the first return value")

                Reflection.NeedValues(Test, First)
                Fire.Size = 14

                local Second = Test:Type(Test.Target(Fire), "table", "the second return value")

                Test:Equal(First.size_xml, 7, "size_xml in the first result")
                Test:Equal(Second.size_xml, 14, "size_xml in the second result")
            end,
        },
    },
}

return Definition
