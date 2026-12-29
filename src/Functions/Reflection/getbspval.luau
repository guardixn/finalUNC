local Bytes = require("@finalUNC/Support/Bytes")
local Identity = require("@finalUNC/Support/Identity")
local Instances = require("@finalUNC/Support/Instances")
local Reflection = require("@finalUNC/Support/Reflection")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Core/Values")

type Test = Types.TestOf<"getbspval">

local function Read(Test: Test, Object: any, Property: string, When: string): any
    local Success: boolean, Value: any = pcall(Test.Target, Object, Property, false)

    if not Success and pcall(Test.Target, Test:Make("Part"), "Velocity") then
        Test:Skip("this executor reads physics values of a part and no BinaryString, as Athena documents it")
    end

    if not Success then
        Test:Fail(`the {When} for {Property}`, "no error", `the error {Test.Describe(Value)}`)
    end

    return Value
end

local function HasBytes(Value: string, Name: string): boolean
    local Number: string = string.pack("<d", 1.5)

    if string.find(Value, Name, 1, true) and string.find(Value, Number, 1, true) then
        return true
    end

    local Smallest: number = #Name + #Number + 9

    return #Value >= math.ceil(Smallest / 3) * 4 and string.find(Value, "^[%w+/]+=*$") ~= nil
end

local Definition: Types.Definition = {
    Name = "getbspval",
    Category = "Reflection",
    Tier = "Extended",
    Lane = "Properties",
    Purpose = "Returns the bytes of a BinaryString property",
    Signature = "getbspval(Object: Instance, Property: string, AsBase64: boolean?): string",
    Cases = {
        {
            Name = "returns the whole value",
            Level = "Core",
            Expect = "AttributesSerialize gives a string with all bytes, as raw bytes or as base64 text",
            Fix = "Use lua_pushlstring with the real length. lua_pushstring stops at the first zero byte, and byte 2 of this value is zero",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local Name: string = Test:Random()

                Part:SetAttribute(Name, 1.5)

                local Value = Identity.Elevated(Test, function()
                    return Read(Test, Part, "AttributesSerialize", "call")
                end)

                Test:Type(Value, "string", "the return value")
                Test:True(
                    HasBytes(Value, Name),
                    "whether the value has the attribute name and its number, or is base64 text of the full length"
                )
            end,
        },
        {
            Name = "reads the bytes from the object itself",
            Level = "Core",
            Expect = "sethiddenproperty writes random bytes to a BinaryStringValue, and a clone of it gives these bytes, raw or as base64 text",
            Fix = "Call the getter of the property descriptor on the Instance. Clone copies the value inside the engine, so a table with the values that sethiddenproperty got has no value for the clone",
            Run = function(Test: Test)
                local Set, Object = Reflection.NeedWriter(Test), Test:Make("BinaryStringValue")
                local Written: string = `{Values.RandomName()}\0{Values.RandomName()}\255`

                if not pcall(Set, Object, "Value", Written) then
                    Test:Skip("sethiddenproperty cannot write a BinaryString. See its own result")
                end

                local Value = Read(Test, Instances.Clone(Test, Object), "Value", "call")

                Test:Type(Value, "string", "the return value")
                Test:True(
                    Value == Written or Bytes.FromBase64(Value) == Written,
                    "whether the result has exactly the bytes of BinaryStringValue.Value, raw or as base64 text"
                )
            end,
        },
        {
            Name = "follows a change",
            Level = "Core",
            Expect = "the result changes after an attribute gets a different number",
            Fix = "Call the getter of the property descriptor at each call. Do not save the bytes",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local First, Second = Identity.Elevated(Test, function()
                    Part:SetAttribute("Level", Values.RandomNumber())

                    local Before = Read(Test, Part, "AttributesSerialize", "first call")

                    Part:SetAttribute("Level", 0.5)

                    return Before, Read(Test, Part, "AttributesSerialize", "second call")
                end)

                Test:Type(First, "string", "the first return value")
                Test:Type(Second, "string", "the second return value")
                Test:True(First ~= Second, "whether the value is different after the attribute changed")
            end,
        },
    },
}

return Definition
