local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"json.validate">

local Definition: Types.Definition = {
    Name = "json.validate",
    Category = "Encoding",
    Tier = "Optional",
    Purpose = "Tells if a text is exactly one complete JSON value",
    Signature = "json.validate(Text: string, Options: any?): (boolean, string?, number?)",
    Cases = {
        {
            Name = "returns true for JSON text (RFC 8259)",
            Level = "Core",
            Expect = "an object, a list, a number, null and a text with escapes give true",
            Fix = "Run the parser of json.decode over the full text, and return true when it reports no error",
            Run = function(Test: Test)
                for _, Text: string in { '{"v":42}', "[]", " -1.5e3 ", "null", '"\\u0041\\n"' } do
                    Test:Equal(
                        (Test:Runs(`json.validate of {Text}`, Test.Target, Text)),
                        true,
                        `the result for {Test.Describe(Text)}`
                    )
                end
            end,
        },
        {
            Name = "returns false for other text (RFC 8259)",
            Level = "Core",
            Expect = "cut text, extra text, a comma before } and an empty text give false, and raise no error",
            Fix = "Catch the error of the parser and return false. Also return false when characters remain after the first value",
            Run = function(Test: Test)
                for _, Text: string in { "{", '{"v":42 trailing', '{"v":42,}', "[1] [2]", "" } do
                    Test:Equal(
                        (Test:Runs(`json.validate of {Text}`, Test.Target, Text)),
                        false,
                        `the result for {Test.Describe(Text)}`
                    )
                end
            end,
        },
        {
            Name = "tells the reason",
            Level = "Strict",
            Expect = "bad text gives a message as the second result",
            Fix = "Return the message of the parser after false, and its position after the message",
            Run = function(Test: Test)
                local _, Message = Test:Runs("json.validate of {", Test.Target, "{")

                Test:Differs(Test:Type(Message, "string", "the second result"), "", "the message")
            end,
        },
    },
}

return Definition
