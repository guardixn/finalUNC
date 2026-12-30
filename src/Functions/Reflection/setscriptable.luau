local Env = require("@finalUNC/Shared/Env")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"setscriptable">

local function IsTurnedOff(Test: Test, Object: Object, Name: string): boolean
    local Ask = Test:Find("isscriptable")

    if not Ask then
        return false
    end

    local Success: boolean, State: boolean? = pcall(Ask, Object, Name)

    return Success and not State
end

local Definition: Types.Definition = {
    Name = "setscriptable",
    Category = "Reflection",
    Tier = "Standard",
    Lane = "Properties",
    Purpose = "Makes a property available or unavailable to normal indexing",
    Signature = "setscriptable(Object: Object, Property: string, State: boolean): boolean?",
    Cases = {
        {
            Name = "true makes a hidden property readable",
            Level = "Core",
            Expect = "after the call, Fire.size_xml can be indexed and gives the size of the Fire",
            Fix = "Set the scriptable bit in the flags of the property descriptor. A change of the isscriptable result alone does not change the index",
            Run = function(Test: Test)
                local Size: number = Values.RandomNumber(6, 20)
                local Fire = Test:Make("Fire", { Size = Size })

                Reflection.Guard(Test, Fire, "size_xml")
                Test:Runs("the call with true", Test.Target, Fire, "size_xml", true)
                Test:Equal(
                    Test:Runs("the index of size_xml", Env.Index, Fire, "size_xml"),
                    Size,
                    "the value of size_xml"
                )
            end,
        },
        {
            Name = "false hides it again",
            Level = "Core",
            Expect = "an index of Fire.size_xml works after true and raises an error after false",
            Fix = "Clear the same bit when State is false. If the property is readable only after false, your State argument is inverted",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")

                Reflection.Guard(Test, Fire, "size_xml")
                Test:Runs("the call with true", Test.Target, Fire, "size_xml", true)
                Test:True(Reflection.CanRead(Fire, "size_xml"), "whether the index works after the call with true")
                Test:Runs("the call with false", Test.Target, Fire, "size_xml", false)
                Test:False(Reflection.CanRead(Fire, "size_xml"), "whether the index works after the call with false")
            end,
        },
        {
            Name = "true makes a hidden property writable",
            Level = "Strict",
            Expect = "Fire.size_xml can be assigned, and Fire.Size shows the new value",
            Fix = "Change the descriptor and not only the __index path. A hook on __index for one Instance does not make the assignment work",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")

                Reflection.Guard(Test, Fire, "size_xml")
                Test:Runs("the call with true", Test.Target, Fire, "size_xml", true)

                local Size: number = Values.RandomNumber(6, 20)

                Test:Runs("the assignment to size_xml", Env.NewIndex, Fire, "size_xml", Size)
                Test:Equal(Fire.Size, Size, "Fire.Size after the assignment")
            end,
        },
        {
            Name = "turns off a normal property",
            Level = "Strict",
            Expect = "after false, Smoke.RiseVelocity cannot be indexed or isscriptable gives false for it, and after true it gives 1",
            Fix = "Accept each property that exists, not only the ones that start as NotScriptable. The flag is the same for all of them",
            Run = function(Test: Test)
                local Smoke = Test:Make("Smoke")

                Test:Defer(function()
                    Reflection.Restore(Test.Target, Smoke, "RiseVelocity", true)
                end)

                Test:Runs("the call with false", Test.Target, Smoke, "RiseVelocity", false)

                if Reflection.CanRead(Smoke, "RiseVelocity") then
                    Test:True(
                        IsTurnedOff(Test, Smoke, "RiseVelocity"),
                        "whether isscriptable says that RiseVelocity is off after the call with false"
                    )
                    Test:Note("an index of RiseVelocity still works. Only isscriptable shows the change here")
                end

                Test:Runs("the call with true", Test.Target, Smoke, "RiseVelocity", true)
                Test:Equal(
                    Test:Runs("the index of RiseVelocity", Env.Index, Smoke, "RiseVelocity"),
                    1,
                    "the value after the call with true"
                )
            end,
        },
        {
            Name = "accepts an Object that is not an Instance",
            Level = "Strict",
            Expect = "IsReplicatedCopy of an EditableImage can be indexed after true and not after false",
            Fix = "Check argument 1 for the Object type too, not only for Instance. An EditableImage has a class descriptor like each Instance, but typeof gives Object",
            Run = function(Test: Test)
                local Image = Reflection.NewImage(Test)

                Reflection.Guard(Test, Image, "IsReplicatedCopy")
                Test:Runs("the call with true", Test.Target, Image, "IsReplicatedCopy", true)

                local Works: boolean = Identity.Elevated(Test, function(): boolean
                    return Reflection.CanRead(Image, "IsReplicatedCopy")
                end)

                Test:True(Works, "whether the index works after the call with true")
                Test:Runs("the call with false", Test.Target, Image, "IsReplicatedCopy", false)
                Test:False(
                    Reflection.CanRead(Image, "IsReplicatedCopy"),
                    "whether the index works after the call with false"
                )
            end,
        },
        {
            Name = "returns the old state",
            Level = "Strict",
            Expect = "the first call with true gives false, and the second one gives true. nil is allowed too",
            Fix = "Save the old bit before you write the new one, and return the old bit. The new state as the result tells the caller nothing",
            Run = function(Test: Test)
                local Fire = Test:Make("Fire")

                Reflection.Guard(Test, Fire, "heat_xml")
                Reflection.Hide(Test, Fire, "heat_xml")

                Test:Differs(Test.Target(Fire, "heat_xml", true), true, "the return value of the first call")
                Test:Differs(Test.Target(Fire, "heat_xml", true), false, "the return value of the second call")
            end,
        },
        {
            Name = "a missing property does not give true",
            Level = "Strict",
            Expect = "a name that is not a property gives false or nil, or the call raises an error",
            Fix = "Test the result of the descriptor lookup before you use it. A missing property has no old state, so true is wrong",
            Run = function(Test: Test)
                local Success: boolean, Result: unknown = pcall(Test.Target, Test:Make("Fire"), Test:Random(), true)

                Test:False(Success and Result == true, "whether the call returned true")
            end,
        },
    },
}

return Definition
