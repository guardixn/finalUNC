local Proof = require("@finalUNC/Support/Proof/Proof")
local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getsignalarguments">

local function ReadNames(Test: Test, ClassName: string, Event: string): { string }
    local Signal = Signals.OfCopy(Test, ClassName, Event)

    return Test:Type(Test.Target(Signal), "table", `the return value for {ClassName}.{Event}`)
end

local function CheckCount(Test: Test, ClassName: string, Event: string, Want: number): ()
    local Count: number = Signals.CountTypes(ReadNames(Test, ClassName, Event))

    Test:Equal(Count, Want, `the number of types of {ClassName}.{Event}`)
end

local function NeedNames(Test: Types.Test): ()
    if next(ReadNames(Test, "Folder", "AncestryChanged")) == nil then
        Test:Skip(
            "the list for AncestryChanged is empty. The docs of Athena say that this function returns values and not types"
        )
    end
end

local Definition: Types.Definition = {
    Name = "getsignalarguments",
    Category = "Signals",
    Tier = "Extended",
    Aliases = { "get_signal_arguments", "getreplicatesignalarguments" },
    Purpose = "Returns the type name of each value that an event passes to its functions",
    Signature = "getsignalarguments(Signal: RBXScriptSignal): {string}",
    Cases = Proof.BeforeEach(NeedNames, {
        {
            Name = "gives two types for AncestryChanged",
            Level = "Core",
            Expect = 'AncestryChanged of a cloned Folder without a parent gives {"Instance", "Instance"}',
            Fix = "Walk the parameter list in the signature of the event descriptor and add the reflection name of each type. The signal holds the descriptor, so do not search the game for the Instance",
            Run = function(Test: Test)
                local Names: { string } = ReadNames(Test, "Folder", "AncestryChanged")

                Test:Same(Names, { "Instance", "Instance" }, "the types of AncestryChanged")
            end,
        },
        {
            Name = "separates events with the same name",
            Level = "Core",
            Expect = "Part.Touched has 1 type and Humanoid.Touched has 2. TextButton.Activated has 2 types and Tool.Activated has none",
            Fix = "Use the event descriptor of the signal. tostring(Signal) gives only the name of the event, so a table with event names as keys is wrong",
            Run = function(Test: Test)
                CheckCount(Test, "Part", "Touched", 1)
                CheckCount(Test, "Humanoid", "Touched", 2)
                CheckCount(Test, "TextButton", "Activated", 2)
                CheckCount(Test, "Tool", "Activated", 0)
            end,
        },
        {
            Name = "agrees with the reflection data of Roblox",
            Level = "Strict",
            Expect = "for five random events of random classes, the number of types is the number of parameters that ReflectionService gives",
            Fix = "Check the offset and the entry size of the parameter list. A wrong offset gives counts such as 178 or 227 on some events only",
            Run = function(Test: Test)
                for _, v: Signals.RandomEvent in Signals.RandomEvents(Test, 5) do
                    local Names = Test:Type(Test.Target(v.Signal), "table", `the return value for {v.Name}`)

                    Test:Equal(Signals.CountTypes(Names), #v.Parameters, `the number of types of {v.Name}`)
                end
            end,
        },
        {
            Name = "names the type of the value and not of the event",
            Level = "Strict",
            Expect = "Folder.Changed gives string or Property, which is the name of Roblox for the type, and NumberValue.Changed gives a number type",
            Fix = "NumberValue has its own Changed event. Use the event descriptor of the signal, not a table with event names as keys",
            Run = function(Test: Test)
                local OfFolder: { string } = ReadNames(Test, "Folder", "Changed")
                local OfNumber: { string } = ReadNames(Test, "NumberValue", "Changed")

                Test:Equal(#OfFolder, 1, "the number of types of Folder.Changed")
                Test:OneOf(OfFolder[1], { "string", "Property" }, "the type of Folder.Changed")
                Test:Equal(#OfNumber, 1, "the number of types of NumberValue.Changed")
                Test:OneOf(OfNumber[1], Signals.NumberTypes, "the type of NumberValue.Changed")
            end,
        },
        {
            Name = "is empty for an event without values",
            Level = "Strict",
            Expect = "Folder.Destroying and TextButton.MouseButton1Click give an empty table, or only the word Variant, which Real uses as a filler",
            Fix = "Return an empty table when the begin and end pointers of the parameter list are equal. Do not return nil",
            Run = function(Test: Test)
                CheckCount(Test, "Folder", "Destroying", 0)
                CheckCount(Test, "TextButton", "MouseButton1Click", 0)
            end,
        },
        {
            Name = "keeps the order of the values",
            Level = "Strict",
            Expect = "UserInputService.InputBegan gives an object type first and a boolean type second",
            Fix = "Add the types from the first parameter to the last one, at the indexes 1 and 2",
            Run = function(Test: Test)
                local Names = Test.Target(game:GetService("UserInputService").InputBegan)

                Test:Equal(#Names, 2, "the number of types of InputBegan")
                Test:OneOf(Names[1], { "Instance", "InputObject" }, "the first type of InputBegan")
                Test:OneOf(Names[2], Signals.BooleanTypes, "the second type of InputBegan")
            end,
        },
        {
            Name = "names simple types",
            Level = "Strict",
            Expect = "AttributeChanged gives a string type, and Humanoid.HealthChanged gives a number type",
            Fix = "Read the type of each parameter. Do not write Instance for all of them",
            Run = function(Test: Test)
                local OfHealth: { string } = ReadNames(Test, "Humanoid", "HealthChanged")

                Test:Same(ReadNames(Test, "Folder", "AttributeChanged"), { "string" }, "the types of AttributeChanged")
                Test:Equal(#OfHealth, 1, "the number of types of HealthChanged")
                Test:OneOf(OfHealth[1], Signals.NumberTypes, "the type of HealthChanged")
            end,
        },
    }),
}

return Definition
