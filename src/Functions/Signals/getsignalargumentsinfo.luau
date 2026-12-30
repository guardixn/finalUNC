local Signals = require("@finalUNC/Support/Instances/Signals")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"getsignalargumentsinfo">

local KnownEvents: { [string]: string } = {
    Folder = "ChildAdded",
    Sound = "DidLoop",
    ClickDetector = "MouseClick",
    Humanoid = "Died",
}

local function ReadInfo(Test: Test, ClassName: string, Event: string): { { Name: string, Type: string } }
    local Signal = Signals.OfCopy(Test, ClassName, Event)

    return Test:Type(Test.Target(Signal), "table", `the return value for {ClassName}.{Event}`)
end

local function CheckNames(Test: Test, ClassName: string, Event: string, Names: { string }): ()
    local Info = ReadInfo(Test, ClassName, Event)

    Test:Equal(#Info, #Names, `the number of entries for {ClassName}.{Event}`)

    for Position: number, v: string in Names do
        Test:Equal(Info[Position].Name, v, `the Name of value {Position} of {ClassName}.{Event}`)
    end
end

local Definition: Types.Definition = {
    Name = "getsignalargumentsinfo",
    Category = "Signals",
    Tier = "Extended",
    Aliases = { "get_signal_arguments_info" },
    Purpose = "Returns the name and the type of each value that an event passes to its functions",
    Signature = "getsignalargumentsinfo(Signal: RBXScriptSignal): {{Name: string, Type: string}}",
    Cases = {
        {
            Name = "gives a name and a type",
            Level = "Core",
            Expect = "Touched of a cloned Part without a parent gives one entry with the Name otherPart and an object type",
            Fix = "Make one table for each parameter of the event signature. The keys are Name and Type, with a capital first letter. The signal holds the event descriptor, so do not search the game for the Instance",
            Run = function(Test: Test)
                local Info = ReadInfo(Test, "Part", "Touched")

                Test:Equal(#Info, 1, "the number of entries for Touched")
                Test:Equal(Info[1].Name, "otherPart", "the Name of the first value of Touched")
                Test:OneOf(Info[1].Type, { "Instance", "BasePart" }, "the Type of the first value of Touched")
            end,
        },
        {
            Name = "keeps the order of the values",
            Level = "Core",
            Expect = "Folder.AncestryChanged gives the names child and parent, in this order",
            Fix = "Read the names from the parameter list of this event descriptor, from the first parameter to the last one",
            Run = function(Test: Test)
                CheckNames(Test, "Folder", "AncestryChanged", { "child", "parent" })
            end,
        },
        {
            Name = "separates events with the same name",
            Level = "Core",
            Expect = "Humanoid.Touched gives the names touchingPart and humanoidPart, although Part.Touched gives otherPart",
            Fix = "Use the event descriptor of the signal. tostring(Signal) gives only the name of the event, so a table with event names as keys is wrong",
            Run = function(Test: Test)
                CheckNames(Test, "Part", "Touched", { "otherPart" })
                CheckNames(Test, "Humanoid", "Touched", { "touchingPart", "humanoidPart" })
            end,
        },
        {
            Name = "gives different types for one event",
            Level = "Strict",
            Expect = "InputBegan gives input with an object type and gameProcessedEvent with a boolean type",
            Fix = "Read the type of each parameter, and use the reflection name of the type, not the name of the C++ class",
            Run = function(Test: Test)
                local Info = Test.Target(game:GetService("UserInputService").InputBegan)

                Test:Equal(#Info, 2, "the number of entries for InputBegan")
                Test:Equal(Info[1].Name, "input", "the Name of the first value")
                Test:OneOf(Info[1].Type, { "Instance", "InputObject" }, "the Type of the first value")
                Test:Equal(Info[2].Name, "gameProcessedEvent", "the Name of the second value")
                Test:OneOf(Info[2].Type, Signals.BooleanTypes, "the Type of the second value")
            end,
        },
        {
            Name = "reads long names and short names",
            Level = "Strict",
            Expect = "FocusLost gives enterPressed and inputThatCausedFocusLoss, and MouseWheelForward gives x and y",
            Fix = "A std::string keeps up to 15 bytes inside the object and longer text behind a pointer. Handle both forms, or use the pointer to the interned name",
            Run = function(Test: Test)
                CheckNames(Test, "TextBox", "FocusLost", { "enterPressed", "inputThatCausedFocusLoss" })
                CheckNames(Test, "Frame", "MouseWheelForward", { "x", "y" })
            end,
        },
        {
            Name = "agrees with the reflection data of Roblox",
            Level = "Strict",
            Expect = "for five random events of random classes, the names are those that ReflectionService gives, in the same order",
            Fix = "Check the offset and the entry size of the parameter list. A wrong offset gives random names or a wrong count on some events only",
            Run = function(Test: Test)
                for _, v: Signals.RandomEvent in Signals.RandomEvents(Test, 5) do
                    local Info = Test:Type(Test.Target(v.Signal), "table", `the return value for {v.Name}`)

                    Test:Equal(Signals.CountTypes(Info), #v.Parameters, `the number of entries for {v.Name}`)

                    for Position: number, Parameter: Signals.Parameter in v.Parameters do
                        Test:Equal(Info[Position].Name, Parameter.Name, `the Name of value {Position} of {v.Name}`)
                    end
                end
            end,
        },
        {
            Name = "is empty for an event without values",
            Level = "Strict",
            Expect = "Folder.Destroying gives an empty table, or only one entry with the Type Variant, which Real uses as a filler",
            Fix = "Return an empty table when the parameter list has no entries. Do not return nil or an entry without fields",
            Run = function(Test: Test)
                Test:Equal(
                    Signals.CountTypes(ReadInfo(Test, "Folder", "Destroying")),
                    0,
                    "the number of values of Destroying"
                )
            end,
        },
        {
            Name = "agrees with getsignalarguments",
            Level = "Strict",
            Expect = "both functions give the same number of values for four events",
            Fix = "Use the same walk over the parameter list in both functions",
            Run = function(Test: Test)
                local GetArguments = Test:Need("getsignalarguments")
                local Success: boolean, Names: any = pcall(GetArguments, Test:Make("Folder").AncestryChanged)

                if not Success or type(Names) ~= "table" or next(Names) == nil then
                    Test:Skip(
                        "getsignalarguments gives no types for AncestryChanged in this executor. See its own result"
                    )
                end

                for ClassName: string, Event: string in KnownEvents do
                    local Signal = Signals.OfCopy(Test, ClassName, Event)

                    Test:Equal(
                        #Test.Target(Signal),
                        #GetArguments(Signal),
                        `the number of entries for {ClassName}.{Event}`
                    )
                end
            end,
        },
    },
}

return Definition
