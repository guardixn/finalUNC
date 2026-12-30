local Identity = require("@finalUNC/Support/Instances/Identity")
local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"sethiddenproperty">

local Definition: Types.Definition = {
    Name = "sethiddenproperty",
    Category = "Reflection",
    Tier = "Standard",
    Lane = "Properties",
    Purpose = "Writes any property, also one that Luau cannot index, and says whether it was hidden",
    Signature = "sethiddenproperty(Object: Object, Property: string, Value: any): boolean",
    Cases = {
        {
            Name = "writes a hidden property",
            Level = "Core",
            Expect = "Fire.Size shows the value that was written to Fire.size_xml",
            Fix = "Call the setter of the property descriptor on the Instance. A table that only gethiddenproperty reads does not change the object",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")
                local Size: number = Values.RandomNumber(6, 20)

                Reflection.Hide(Test, Fire, "size_xml")
                Test:Runs("the call for size_xml", Test.Target, Fire, "size_xml", Size)
                Test:Equal(Fire.Size, Size, "Fire.Size, which uses the same value as size_xml")
            end,
        },
        {
            Name = "writes into the object itself",
            Level = "Core",
            Expect = "random numbers in a hidden property of three objects are also in a clone of each one. Nothing else in a clone may hold the number, such as an attribute",
            Fix = "Call the setter of the property descriptor on the Instance. Clone copies the value inside the engine, so a table that only gethiddenproperty reads has no value for the clone",
            Run = function(Test: Test)
                local Hidden, Get = Reflection.HiddenNumbers(), Reflection.NeedReader(Test)

                Reflection.CheckClones(Test, Test.Target, Hidden, function(Copy: Instance, Value: number): ()
                    Test:Equal(
                        (Get(Copy, Hidden.Name)),
                        Value,
                        `{Hidden.ClassName}.{Hidden.Name} of a clone, from gethiddenproperty`
                    )
                end)
            end,
        },
        {
            Name = "returns true for a hidden property",
            Level = "Strict",
            Expect = "the result is exactly true for Fire.size_xml",
            Fix = "Return the inverted scriptable flag of the property descriptor after the write",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")

                Reflection.Hide(Test, Fire, "size_xml")
                Test:True(Test:Runs("the call for size_xml", Test.Target, Fire, "size_xml", 9), "the return value")
            end,
        },
        {
            Name = "writes a normal property",
            Level = "Core",
            Expect = "Part.Transparency changes to the new value",
            Fix = "Accept scriptable properties too. Call the setter of the descriptor in both cases, without a check of the scriptable flag",
            Run = function(Test: Test)
                local Part = Test:Make("Part")

                Reflection.Guard(Test, Part, "Transparency")
                local Value: number = Values.RandomNumber(1, 255) / 256

                Test:Runs("the call for Transparency", Test.Target, Part, "Transparency", Value)
                Test:Equal(Part.Transparency, Value, "Part.Transparency after the call")
            end,
        },
        {
            Name = "returns false for a normal property",
            Level = "Strict",
            Expect = "the result is exactly false for Part.Transparency",
            Fix = "The result says whether the property was hidden, not whether the write worked. Do not return true for each successful write",
            Run = function(Test: Test)
                local Part = Test:Make("Part")

                Reflection.Guard(Test, Part, "Transparency")
                Test:False(
                    Test:Runs("the call for Transparency", Test.Target, Part, "Transparency", 0.5),
                    "the return value"
                )
            end,
        },
        {
            Name = "gethiddenproperty reads the new value",
            Level = "Strict",
            Expect = "gethiddenproperty gives the number that was written to Fire.heat_xml",
            Fix = "Both functions must use the getter and the setter of the same property descriptor",
            Run = function(Test: Test)
                local Get = Test:Need("gethiddenproperty")
                local Fire = Test:Make("Fire")

                Reflection.Hide(Test, Fire, "heat_xml")
                local Heat: number = Values.RandomNumber(10, 25)

                Test:Runs("the call for heat_xml", Test.Target, Fire, "heat_xml", Heat)
                Test:Equal(Get(Fire, "heat_xml"), Heat, "the result of gethiddenproperty")
            end,
        },
        {
            Name = "changes only the given Instance",
            Level = "Strict",
            Expect = "a second Fire keeps the size 5",
            Fix = "Write to the Instance in argument 1. Do not change the default value or other data that the class shares",
            Run = function(Test: Test)
                local First, Second = Test:Make("Fire"), Test:Make("Fire")

                Reflection.Hide(Test, First, "size_xml")
                Test:Runs("the call for the first Fire", Test.Target, First, "size_xml", 17)
                Test:Equal(First.Size, 17, "the size of the first Fire")
                Test:Equal(Second.Size, 5, "the size of the second Fire")
            end,
        },
        {
            Name = "writes all bytes of a BinaryString",
            Level = "Strict",
            Expect = "BinaryStringValue.Value keeps text with a zero byte and bytes above 127",
            Fix = "Read the argument with luaL_checklstring and build the std::string with its length. A plain char pointer stops at the first zero byte",
            Run = function(Test: Test)
                local Get = Test:Need("gethiddenproperty")
                local Object = Test:Make("BinaryStringValue")
                local Bytes: string = `{Values.RandomName()}\0{Values.RandomName()}\255\1`

                Reflection.Hide(Test, Object, "Value")
                Test:Runs("the call for Value", Test.Target, Object, "Value", Bytes)
                Test:Equal(Get(Object, "Value"), Bytes, "the bytes from gethiddenproperty")
            end,
        },
        {
            Name = "writes an EnumItem",
            Level = "Strict",
            Expect = "Part.Shape is Ball after a write of Enum.PartType.Ball to Part.shape",
            Fix = "Convert an EnumItem to the value of the enum property, in the same way as a normal assignment does",
            Run = function(Test: Test)
                local Part = Test:Make("Part")

                Reflection.Hide(Test, Part, "shape")
                Test:Runs("the call for shape", Test.Target, Part, "shape", Enum.PartType.Ball)
                Test:Equal(Part.Shape, Enum.PartType.Ball, "Part.Shape after the call")
            end,
        },
        {
            Name = "writes a false value",
            Level = "Strict",
            Expect = "Part.Anchored changes from true to false",
            Fix = "Test the number of arguments, not whether the value is true. Code such as if Value then ignores false",
            Run = function(Test: Test)
                local Part = Test:Make("Part", { Anchored = true })

                Reflection.Guard(Test, Part, "Anchored")
                Test:Runs("the call for Anchored", Test.Target, Part, "Anchored", false)
                Test:False(Part.Anchored, "Part.Anchored after the call")
            end,
        },
        {
            Name = "writes a protected property",
            Level = "Strict",
            Expect = "DefinesCapabilities on a Folder changes from false to true",
            Fix = "Call the setter directly, so the security of the property does not matter. DefinesCapabilities needs RobloxSecurity for a normal write",
            Run = function(Test: Test)
                local Get = Test:Need("gethiddenproperty")
                local Folder = Test:Make("Folder")
                local Value = Identity.Elevated(Test, function()
                    Test:Runs("the call for DefinesCapabilities", Test.Target, Folder, "DefinesCapabilities", true)

                    return (Get(Folder, "DefinesCapabilities"))
                end)

                Test:Equal(Value, true, "the result of gethiddenproperty after the write")
            end,
        },
        {
            Name = "works at the identity of the script",
            Level = "Strict",
            Expect = "ScreenGui.OnTopOfCoreBlur changes to true, and the script does not set a higher identity first",
            Fix = "Do not check the write security of the property against the identity of the caller. Interface libraries set this property directly, so raise the identity inside the function or call the setter without the check",
            Run = function(Test: Test)
                local Get = Test:Need("gethiddenproperty")
                local Gui = Test:Make("ScreenGui")

                Test:Runs("the call for OnTopOfCoreBlur", Test.Target, Gui, "OnTopOfCoreBlur", true)

                local Value = Identity.Elevated(Test, function()
                    return (Get(Gui, "OnTopOfCoreBlur"))
                end)

                Test:Equal(Value, true, "the result of gethiddenproperty after the write")
            end,
        },
        {
            Name = "does not change what a script can index",
            Level = "Strict",
            Expect = "after the calls, an index of Smoke.riseVelocity_xml still fails and an index of Smoke.RiseVelocity still works",
            Fix = "Do not build this function on setscriptable. If you do, set the flag back to the state that it had before, also after an error. A constant false hides a normal property from all scripts of the game",
            Run = function(Test: Test)
                local Smoke = Test:Make("Smoke")

                Reflection.Hide(Test, Smoke, "riseVelocity_xml")
                Reflection.Guard(Test, Smoke, "riseVelocity_xml")
                Reflection.Guard(Test, Smoke, "RiseVelocity")
                Test:Runs("the call for riseVelocity_xml", Test.Target, Smoke, "riseVelocity_xml", 6)
                Test:Equal(Smoke.RiseVelocity, 6, "Smoke.RiseVelocity after the call")
                Test:False(
                    Reflection.CanRead(Smoke, "riseVelocity_xml"),
                    "whether an index of riseVelocity_xml works after the call"
                )
                Test:Runs("the call for RiseVelocity", Test.Target, Smoke, "RiseVelocity", 7)
                Test:True(
                    Reflection.CanRead(Smoke, "RiseVelocity"),
                    "whether an index of RiseVelocity works after the call"
                )
            end,
        },
        {
            Name = "a wrong type does not change the value",
            Level = "Strict",
            Expect = "a table for Fire.size_xml raises an error or does nothing, and Fire.Size stays 5",
            Fix = "Check the Luau type before you convert the value. lua_tonumber gives 0 for a table, and that 0 must not reach the setter",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")

                Reflection.Hide(Test, Fire, "size_xml")
                pcall(Test.Target, Fire, "size_xml", {})
                Test:Equal(Fire.Size, 5, "Fire.Size after a write of a table")
            end,
        },
        {
            Name = "a property of another class raises an error",
            Level = "Strict",
            Expect = "size_xml belongs to Fire, and shape belongs to Part. With a Folder and a TrussPart, the call raises an error",
            Fix = "Look the name up in the descriptor of this class and its base classes. A table with all properties of all classes reads the memory of the Folder at the offset of a Fire",
            Run = function(Test: Test)
                Test:Rejects("size_xml of a Folder", Test.Target, Test:Make("Folder"), "size_xml", 5)
                Test:Rejects("shape of a TrussPart", Test.Target, Test:Make("TrussPart"), "shape", Enum.PartType.Ball)
            end,
        },
        {
            Name = "a missing property raises an error",
            Level = "Strict",
            Expect = "a random name, a name in the wrong case and a number each raise an error",
            Fix = "Test the result of the descriptor lookup before you use it, and raise an error if there is none. Check the type of the name with luaL_checktype, because luaL_checkstring accepts numbers",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")

                Test:Rejects("a random name", Test.Target, Fire, Test:Random(), 1)
                Test:Rejects('"name" and not "Name"', Test.Target, Fire, "name", "text")
                Test:Rejects("the number 1 as name", Test.Target, Fire, 1, 1)
            end,
        },
        {
            Name = "rejects a value that is not an Instance",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "nil and a signal each raise an error",
            Fix = "lua_isuserdata is true for each Roblox type. Compare lua_userdatatag, or the metatable, with those of an Object before you read the pointer",
            Run = function(Test: Test)
                Test:Rejects("the call with nil", Test.Target, nil, "Name", "text")
                Test:Rejects("the call with a signal", Test.Target, game:GetService("RunService").Heartbeat, "Name", "")
            end,
        },
    },
}

return Definition
