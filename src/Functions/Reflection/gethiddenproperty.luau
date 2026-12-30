local Env = require("@finalUNC/Shared/Env")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"gethiddenproperty">

local Definition: Types.Definition = {
    Name = "gethiddenproperty",
    Category = "Reflection",
    Tier = "Standard",
    Lane = "Properties",
    Purpose = "Reads any property, also one that Luau cannot index, and says whether it was hidden",
    Signature = "gethiddenproperty(Object: Object, Property: string): (any, boolean)",
    Cases = {
        {
            Name = "reads a hidden property",
            Level = "Core",
            Expect = "Fire.size_xml gives the current size, and it follows a change of Fire.Size",
            Fix = "Call the getter of the property descriptor on the Instance. A default value from an API dump is wrong after the first change",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")
                local Size: number = Values.RandomNumber(6, 20)

                Reflection.Hide(Test, Fire, "size_xml")
                Fire.Size = Size
                Test:Equal(
                    Test:Runs("the call for size_xml", Test.Target, Fire, "size_xml"),
                    Size,
                    "result 1, after Fire.Size was set"
                )
                Fire.Size = Size + 5
                Test:Equal(Test.Target(Fire, "size_xml"), Size + 5, "result 1, after Fire.Size was changed again")
            end,
        },
        {
            Name = "reads the value from the object itself",
            Level = "Core",
            Expect = "sethiddenproperty writes random numbers to a hidden property of three objects, and a clone of each one gives its number. Nothing else in a clone may hold the number, such as an attribute",
            Fix = "Call the getter of the property descriptor on the Instance. Clone copies the value inside the engine, so a table with the values that sethiddenproperty got, or a list of visible twins such as Size for size_xml, has no value for the clone",
            Run = function(Test: Test)
                local Hidden = Reflection.HiddenNumbers()

                Reflection.CheckClones(
                    Test,
                    Reflection.NeedWriter(Test),
                    Hidden,
                    function(Copy: Instance, Value: number): ()
                        Test:Equal(
                            Test:Runs(`the call for {Hidden.Name}`, Test.Target, Copy, Hidden.Name),
                            Value,
                            `result 1 for {Hidden.ClassName}.{Hidden.Name} of a clone`
                        )
                    end
                )
            end,
        },
        {
            Name = "second result is true for a hidden property",
            Level = "Strict",
            Expect = "result 2 is exactly true for Fire.size_xml",
            Fix = "Return two values. The second one is the inverted scriptable flag of the property descriptor",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")

                Reflection.Hide(Test, Fire, "size_xml")

                local _, Hidden = Test:Runs("the call for size_xml", Test.Target, Fire, "size_xml")

                Test:True(Hidden, "result 2")
            end,
        },
        {
            Name = "reads a normal property",
            Level = "Core",
            Expect = "Fire.Heat gives its value, although a script can index it",
            Fix = "Accept scriptable properties too. Scripts call this function for each property and do not check first which kind it is",
            Run = function(Test: Test)
                local Heat: number = Values.RandomNumber(10, 25)
                local Fire = Test:Make("Fire", { Heat = Heat })

                Reflection.Guard(Test, Fire, "Heat")
                Test:Equal(Test:Runs("the call for Heat", Test.Target, Fire, "Heat"), Heat, "result 1")
            end,
        },
        {
            Name = "gives the same value as an index",
            Level = "Strict",
            Expect = "20 random properties with a number, a text or a boolean give the value that Object[Property] gives",
            Fix = "Find each property through its descriptor and convert the value as a normal index does. A list of known properties always misses some",
            Run = function(Test: Test)
                local Comparable: { [string]: boolean } = {
                    bool = true,
                    double = true,
                    float = true,
                    int = true,
                    string = true,
                }
                local Count: number = 0

                for _, v: Reflection.Member in Reflection.RandomMembers(Test) do
                    if not v.IsScriptable or not Comparable[v.Type] or Count == 20 then
                        continue
                    end

                    Count += 1
                    Reflection.Guard(Test, v.Object, v.Name)
                    Test:Equal(
                        Test:Runs(`the call for {v.Label}`, Test.Target, v.Object, v.Name),
                        Env.Index(v.Object, v.Name),
                        `result 1 for {v.Label}`
                    )
                end
            end,
        },
        {
            Name = "second result is false for a normal property",
            Level = "Strict",
            Expect = "result 2 is exactly false for Fire.Heat",
            Fix = "Read the scriptable flag of this property. A constant true tells a script that each property is hidden",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")

                Reflection.Guard(Test, Fire, "Heat")

                local _, Hidden = Test:Runs("the call for Heat", Test.Target, Fire, "Heat")

                Test:False(Hidden, "result 2")
            end,
        },
        {
            Name = "second result depends only on NotScriptable",
            Level = "Strict",
            Expect = "Position (Hidden tag), DataCost (needs a higher identity) and Size give false as result 2, and size gives true",
            Fix = "Do not use the Hidden tag or the security of the property for result 2. Use only the scriptable flag, and compare the name with its case, because Part has the two properties Size and size",
            Run = function(Test: Test)
                local Part = Test:Make("Part", { Position = Vector3.new(1, 2, 3) })

                Reflection.Hide(Test, Part, "size")
                Reflection.Guard(Test, Part, "Position")
                Reflection.Guard(Test, Part, "Size")

                local Position, First = Test:Runs("the call for Position", Test.Target, Part, "Position")
                local Cost, Second = Identity.Elevated(Test, function()
                    local Before: boolean = Reflection.CanRead(Part, "DataCost")
                    local Value, Hidden = Test:Runs("the call for DataCost", Test.Target, Part, "DataCost")

                    Reflection.Repair(Part, "DataCost", Before)

                    return Value, Hidden
                end)

                Test:Equal(Position, Vector3.new(1, 2, 3), "result 1 for Part.Position")
                Test:False(First, "result 2 for Part.Position")
                Test:Type(Cost, "number", "result 1 for Part.DataCost")
                Test:False(Second, "result 2 for Part.DataCost")
                Test:False(select(2, Test.Target(Part, "Size")), "result 2 for Part.Size")
                Test:True(select(2, Test.Target(Part, "size")), "result 2 for Part.size")
            end,
        },
        {
            Name = "returns all bytes of a BinaryString",
            Level = "Strict",
            Expect = "AttributesSerialize contains the name and the value of an attribute as raw bytes",
            Fix = "Use lua_pushlstring with the real length. lua_pushstring stops at the first zero byte, which is byte 2 here. Do not encode the bytes as base64",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder")
                local Name: string = Test:Random()

                Folder:SetAttribute(Name, 1.5)

                local Value = Identity.Elevated(Test, function()
                    Reflection.Hide(Test, Folder, "AttributesSerialize")

                    return (Test:Runs("the call for AttributesSerialize", Test.Target, Folder, "AttributesSerialize"))
                end)

                Test:Type(Value, "string", "result 1")
                Test:True(string.find(Value, Name, 1, true) ~= nil, "whether the bytes contain the attribute name")
                Test:True(
                    string.find(Value, string.pack("<d", 1.5), 1, true) ~= nil,
                    "whether the bytes contain the number 1.5 as a double"
                )
            end,
        },
        {
            Name = "reads values that Roblox made itself",
            Level = "Strict",
            Expect = "BasePart.Color3uint8 is a Color3 with the color of the part, and Workspace.CollisionGroupData has the text Default, the name of the first collision group",
            Fix = "Convert each type to its Luau value: Color3uint8 to a Color3, and a BinaryString to its raw bytes. Do not return the packed number, a pointer or Base64 text",
            Run = function(Test: Test)
                local Red: number, Green: number, Blue: number =
                    Values.RandomNumber(1, 254), Values.RandomNumber(1, 254), Values.RandomNumber(1, 254)
                local Part = Test:Make("Part", { Color = Color3.fromRGB(Red, Green, Blue) })
                local Color, IsHidden: boolean = Test:Runs("the call for Color3uint8", Test.Target, Part, "Color3uint8")
                local Read: Color3 = Test:Type(Color, "Color3", "result 1 for Color3uint8")
                local Groups: unknown = Identity.Elevated(Test, function(): unknown
                    return (Test:Runs("the call for CollisionGroupData", Test.Target, workspace, "CollisionGroupData"))
                end)

                Test:Same(
                    { math.round(Read.R * 255), math.round(Read.G * 255), math.round(Read.B * 255) },
                    { Red, Green, Blue },
                    "the channels of Color3uint8"
                )
                Test:True(IsHidden, "result 2 for Color3uint8")
                Test:True(
                    type(Groups) == "string" and string.find(Groups, "Default", 1, true) ~= nil,
                    "whether CollisionGroupData has the text Default"
                )
            end,
        },
        {
            Name = "returns the content of a SharedString",
            Level = "Strict",
            Expect = "Tags of a Folder with two tags gives both names with a zero byte between them",
            Fix = "A SharedString property holds a pointer to shared content. Push the bytes of the content with lua_pushlstring. Do not push the hash or the address, and do not stop at the zero byte",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder")
                local First: string, Second: string = Test:Random(), Test:Random()

                Folder:AddTag(First)
                Folder:AddTag(Second)

                local Value = Identity.Elevated(Test, function()
                    Reflection.Hide(Test, Folder, "Tags")

                    return (Test:Runs("the call for Tags", Test.Target, Folder, "Tags"))
                end)

                Test:OneOf(Value, { `{First}\0{Second}`, `{Second}\0{First}` }, "result 1")
            end,
        },
        {
            Name = "returns a false value",
            Level = "Strict",
            Expect = "DefinesCapabilities on a new Folder gives false",
            Fix = "Do not treat a value of false as a failed read. Code such as Value or nil turns it into nil",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder")
                local Value = Identity.Elevated(Test, function()
                    Reflection.Hide(Test, Folder, "DefinesCapabilities")

                    return (Test:Runs("the call for DefinesCapabilities", Test.Target, Folder, "DefinesCapabilities"))
                end)

                Test:Equal(Value, false, "result 1")
            end,
        },
        {
            Name = "returns an EnumItem",
            Level = "Strict",
            Expect = "Part.shape gives Enum.PartType.Ball after Part.Shape was set to it",
            Fix = "Convert the value in the same way as a normal index. An enum property gives an EnumItem, not its number",
            Run = function(Test: Test)
                local Part = Test:Make("Part", { Shape = Enum.PartType.Ball })

                Reflection.Hide(Test, Part, "shape")
                Test:Equal(Test:Runs("the call for shape", Test.Target, Part, "shape"), Enum.PartType.Ball, "result 1")
            end,
        },
        {
            Name = "reads a SystemAddress",
            Level = "Strict",
            Expect = "Part.NetworkOwnerV3 gives a value that is not nil",
            Fix = "Add a conversion for the SystemAddress type. A normal index never needs it, so a function that is built on setscriptable fails here",
            Run = function(Test: Test)
                local Part = Test:Make("Part")

                Reflection.Hide(Test, Part, "NetworkOwnerV3")

                local Value = Test:Runs("the call for NetworkOwnerV3", Test.Target, Part, "NetworkOwnerV3")

                Test:Differs(Value, nil, "result 1")
            end,
        },
        {
            Name = "prefers the class over its base class",
            Level = "Strict",
            Expect = "parent and name of an AnimationRigData give their own bytes, not the values of Instance.Parent and Instance.Name",
            Fix = "Search the exact name in the class and in all its base classes before you try another spelling. AnimationRigData has the BinaryString properties parent and name, so a search that ignores case finds the wrong property",
            Run = function(Test: Test)
                local Name: string = Test:Random()
                local Rig = Test:Make("AnimationRigData", {
                    Name = Name,
                    Parent = Test:Make("Folder"),
                })

                for _, v: string in { "parent", "name" } do
                    local Value = Test:Runs(`the call for {v}`, Test.Target, Rig, v)

                    Test:Type(Value, "string", `result 1 for {v}`)
                    Test:False(Value == Name, `whether result 1 for {v} is the value of Instance.Name`)
                end
            end,
        },
        {
            Name = "does not change what a script can index",
            Level = "Strict",
            Expect = "after the calls, an index of Smoke.opacity_xml still fails and an index of Smoke.Opacity still works",
            Fix = "Do not build this function on setscriptable. If you do, set the flag back to the state that it had before, also after an error. A constant false hides a normal property from all scripts of the game",
            Run = function(Test: Test)
                local Smoke = Test:Make("Smoke", { Opacity = 0.25 })

                Reflection.Hide(Test, Smoke, "opacity_xml")
                Reflection.Guard(Test, Smoke, "opacity_xml")
                Reflection.Guard(Test, Smoke, "Opacity")
                Test:Equal(Test:Runs("the call for opacity_xml", Test.Target, Smoke, "opacity_xml"), 0.25, "result 1")
                Test:False(
                    Reflection.CanRead(Smoke, "opacity_xml"),
                    "whether an index of opacity_xml works after the call"
                )
                Test:Runs("the call for Opacity", Test.Target, Smoke, "Opacity")
                Test:True(Reflection.CanRead(Smoke, "Opacity"), "whether an index of Opacity works after the call")
            end,
        },
        {
            Name = "accepts an Object that is not an Instance",
            Level = "Strict",
            Expect = "an EditableImage gives its Size, and a boolean for the hidden property IsReplicatedCopy",
            Fix = "Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object",
            Run = function(Test: Test)
                local Image = Reflection.NewImage(Test)

                Test:Equal(Test:Runs("the call for Size", Test.Target, Image, "Size"), Image.Size, "result 1 for Size")
                Test:Type(
                    Test:Runs("the call for IsReplicatedCopy", Test.Target, Image, "IsReplicatedCopy"),
                    "boolean",
                    "result 1 for IsReplicatedCopy"
                )
            end,
        },
        {
            Name = "a property of another class raises an error",
            Level = "Strict",
            Expect = "size_xml belongs to Fire, and shape belongs to Part. With a Folder and a TrussPart, the call raises an error",
            Fix = "Look the name up in the descriptor of this class and its base classes. A table with all properties of all classes reads the memory of the Folder at the offset of a Fire",
            Run = function(Test: Test)
                Test:Rejects("size_xml of a Folder", Test.Target, Test:Make("Folder"), "size_xml")
                Test:Rejects("shape of a TrussPart", Test.Target, Test:Make("TrussPart"), "shape")
            end,
        },
        {
            Name = "a missing property raises an error",
            Level = "Strict",
            Expect = "an unknown name, the name of a child, a name in the wrong case and a number each raise an error",
            Fix = "Look for the exact name in the class descriptor only, and raise an error if it is not there. Do not index the Instance, because an index also finds children. Check the type of the name with luaL_checktype, because luaL_checkstring accepts numbers",
            Run = function(Test: Test)
                local Folder = Test:Make("Folder")
                local Child = Test:Make("Folder", {
                    Name = Test:Random(),
                    Parent = Folder,
                })

                Test:Rejects("a random name", Test.Target, Folder, Test:Random())
                Test:Rejects("the name of a child", Test.Target, Folder, Child.Name)
                Test:Rejects('"name" and not "Name"', Test.Target, Folder, "name")
                Test:Rejects("the number 1 as name", Test.Target, Folder, 1)
            end,
        },
        {
            Name = "rejects a value that is not an Instance",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "nil and a signal each raise an error",
            Fix = "lua_isuserdata is true for each Roblox type. Compare lua_userdatatag, or the metatable, with those of an Object before you read the pointer",
            Run = function(Test: Test)
                Test:Rejects("the call with nil", Test.Target, nil, "Name")
                Test:Rejects("the call with a signal", Test.Target, game:GetService("RunService").Heartbeat, "Name")
            end,
        },
        {
            Name = "reads a destroyed Instance",
            Level = "Strict",
            Expect = "Fire.size_xml gives the last size after Destroy",
            Fix = "Do not refuse an Instance without a parent. Destroy locks the parent, but the object and its properties still exist",
            Run = function(Test: Test)
                local Size: number = Values.RandomNumber(6, 20)
                local Fire = Test:Make("Fire", { Size = Size })

                Reflection.Hide(Test, Fire, "size_xml")
                Fire:Destroy()
                Test:Equal(Test:Runs("the call after Destroy", Test.Target, Fire, "size_xml"), Size, "result 1")
            end,
        },
    },
}

return Definition
