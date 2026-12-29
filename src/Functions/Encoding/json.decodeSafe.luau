local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"json.decodeSafe">

local Definition: Types.Definition = {
    Name = "json.decodeSafe",
    Category = "Encoding",
    Tier = "Extended",
    Aliases = { "json.tryDecode" },
    Purpose = "Converts JSON text to a Luau value and reports bad text with a result in place of an error",
    Signature = "json.decodeSafe(Text: string, Options: any?): (boolean, any, string?, number?)",
    Cases = {
        {
            Name = "returns true and the value",
            Level = "Core",
            Expect = "[5] gives true and a list with 5",
            Fix = "Push true first and the value after it, and return both from the C function",
            Run = function(Test: Test)
                local Success, Value = Test:Runs("json.decodeSafe of [5]", Test.Target, "[5]")

                Test:Equal(Success, true, "the first result")
                Test:Equal(Test:Type(Value, "table", "the second result")[1], 5, "the first item of the list")
            end,
        },
        {
            Name = "returns false for bad text",
            Level = "Core",
            Expect = "{ and [1] x give false and nil, and raise no error",
            Fix = "Catch the error of the parser inside the C function. Push false, nil, the message and the position",
            Run = function(Test: Test)
                for _, Text: string in { "{", "[1] x" } do
                    local Success, Value = Test:Runs(`json.decodeSafe of {Text}`, Test.Target, Text)

                    Test:Equal(Success, false, `the first result for {Text}`)
                    Test:Equal(Value, nil, `the second result for {Text}`)
                end
            end,
        },
        {
            Name = "keeps the value false apart from an error",
            Level = "Strict",
            Expect = "the text false gives true and false",
            Fix = "Set the first result from the state of the parser, not from the value that it read",
            Run = function(Test: Test)
                local Success, Value = Test:Runs("json.decodeSafe of false", Test.Target, "false")

                Test:Equal(Success, true, "the first result")
                Test:Equal(Value, false, "the second result")
            end,
        },
        {
            Name = "tells the reason and the position",
            Level = "Strict",
            Expect = "bad text gives a message as the third result and a byte position as the fourth result",
            Fix = "Pass the message of the parser on as a text, and its position as a number. The user needs both to find the mistake",
            Run = function(Test: Test)
                local _, _, Message, Position = Test:Runs("json.decodeSafe of [1,", Test.Target, "[1,")

                Test:Differs(Test:Type(Message, "string", "the third result"), "", "the message")
                Test:Type(Position, "number", "the fourth result")
            end,
        },
    },
}

return Definition
