local Bytes = require("@finalUNC/Support/Files/Bytes")
local Identity = require("@finalUNC/Support/Instances/Identity")
local Reflection = require("@finalUNC/Support/Instances/Reflection")
local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"getbspval">

local function ReadsPhysicsOnly(Test: Test): boolean
    local Part = Test:Make("Part")

    return (pcall(function(): ()
        Test.Target(Part, "Velocity")
    end))
end

local function Read(Test: Test, Object: Instance, Property: string): string
    local Success: boolean, Value: any = pcall(Test.Target, Object, Property, false)

    if not Success and ReadsPhysicsOnly(Test) then
        Test:Skip("this executor reads physics values of a part and no BinaryString, as Athena documents it")
    elseif not Success then
        Test:Fail(`the call for {Property}`, "no error", `the error {Test.Describe(Value)}`)
    end

    return Test:Type(Value, "string", `the return value for {Property}`)
end

local function HasAttribute(Value: string, Name: string, Number: number): boolean
    return string.find(Value, Name, 1, true) ~= nil and string.find(Value, string.pack("<d", Number), 1, true) ~= nil
end

local function NewBytes(): string
    return `{Values.RandomName()}\0{Values.RandomName()}\255`
end

local Definition: Types.Definition = {
    Name = "getbspval",
    Category = "Reflection",
    Tier = "Optional",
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
                local Part, Name: string = Test:Make("Part"), Test:Random()

                Part:SetAttribute(Name, 1.5)

                local Value: string = Identity.Elevated(Test, function(): string
                    return Read(Test, Part, "AttributesSerialize")
                end)

                Test:True(
                    HasAttribute(Value, Name, 1.5) or HasAttribute(Bytes.FromBase64(Value), Name, 1.5),
                    "whether the value has the attribute name and its number, raw or as base64 text"
                )
            end,
        },
        {
            Name = "reads the bytes from the object itself",
            Level = "Core",
            Expect = "sethiddenproperty writes random bytes to three BinaryStringValues, and a clone of each one gives its bytes, raw or as base64 text. Nothing else in a clone may hold them, such as an attribute",
            Fix = "Call the getter of the property descriptor on the Instance. Clone copies the value inside the engine, so a table with the values that sethiddenproperty got has no value for the clone",
            Run = function(Test: Test)
                local Write = Reflection.NeedWriter(Test)

                if not pcall(Write, Test:Make("BinaryStringValue"), "Value", "text") then
                    Test:Skip("sethiddenproperty cannot write a BinaryString. See its own result")
                end

                Reflection.CheckClones(Test, Write, {
                    ClassName = "BinaryStringValue",
                    Name = "Value",
                    Values = { NewBytes(), NewBytes(), NewBytes() },
                }, function(Copy: Instance, Want: string): ()
                    local Value: string = Read(Test, Copy, "Value")

                    Test:True(
                        Value == Want or Bytes.FromBase64(Value) == Want,
                        "whether the result has exactly the bytes of BinaryStringValue.Value, raw or as base64 text"
                    )
                end)
            end,
        },
        {
            Name = "follows a change",
            Level = "Core",
            Expect = "the result changes after an attribute gets a different number",
            Fix = "Call the getter of the property descriptor at each call. Do not save the bytes",
            Run = function(Test: Test)
                local Part = Test:Make("Part")
                local First: string, Second: string = Identity.Elevated(Test, function(): (string, string)
                    Part:SetAttribute("Level", Values.RandomNumber())

                    local Before: string = Read(Test, Part, "AttributesSerialize")

                    Part:SetAttribute("Level", 0.5)

                    return Before, Read(Test, Part, "AttributesSerialize")
                end)

                Test:True(First ~= Second, "whether the value is different after the attribute changed")
            end,
        },
    },
}

return Definition
