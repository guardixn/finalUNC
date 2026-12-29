local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"json.encode">

local function Encode(Test: Test, Value: any, What: string): string
    return Test:Type(Test:Runs(`json.encode of {What}`, Test.Target, Value), "string", `the JSON text of {What}`)
end

local function Read(Test: Test, Text: string, What: string): any
    local Success: boolean, Value: any = pcall(function()
        return game:GetService("HttpService"):JSONDecode(Text)
    end)

    if not Success then
        Test:Fail(`the JSON text of {What}`, "text that HttpService:JSONDecode can read", Test.Describe(Text))
    end

    return Value
end

local function Compact(Text: string): string
    return (string.gsub(string.gsub(Text, "%s", ""), "%.0", ""))
end

local Definition: Types.Definition = {
    Name = "json.encode",
    Category = "Encoding",
    Tier = "Extended",
    Aliases = { "json.stringify" },
    Purpose = "Converts a Luau value to JSON text",
    Signature = "json.encode(Value: any, Options: any?): string",
    Cases = {
        {
            Name = "writes single values and lists (RFC 8259)",
            Level = "Core",
            Expect = '1, "a", true and nil give 1, "a", true and null, and {1, 2, 3} gives [1,2,3]. Spaces and the form 1.0 are allowed',
            Fix = "Select the output by the type of the value. A table with the keys 1 to #Table is an array, and nil at the top is the word null",
            Run = function(Test: Test)
                Test:Equal(Compact(Encode(Test, 1, "the number 1")), "1", "the JSON text of the number 1")
                Test:Equal(Compact(Encode(Test, "a", "the text a")), '"a"', "the JSON text of the text a")
                Test:Equal(Compact(Encode(Test, true, "true")), "true", "the JSON text of true")
                Test:Equal(Compact(Encode(Test, nil, "nil")), "null", "the JSON text of nil")
                Test:Equal(Compact(Encode(Test, { 1, 2, 3 }, "a list")), "[1,2,3]", "the JSON text of a list")
            end,
        },
        {
            Name = "writes nested tables that Roblox can read",
            Level = "Core",
            Expect = "HttpService:JSONDecode gives the same nested data back",
            Fix = "Write each key as a text in quotation marks, then a colon and the value. Put commas only between the items",
            Run = function(Test: Test)
                local Value: any = {
                    name = Test:Random(),
                    enabled = false,
                    points = { { x = 1, y = -2.5 }, { x = 3, y = 0 } },
                    tags = { "a", "b" },
                }

                Test:Same(
                    Read(Test, Encode(Test, Value, "a nested table"), "a nested table"),
                    Value,
                    "the data after both conversions"
                )
            end,
        },
        {
            Name = "escapes special characters (RFC 8259 section 7)",
            Level = "Core",
            Expect = "a quotation mark, a backslash, a line break, a zero byte and UTF-8 letters come back without a change",
            Fix = 'Write \\" and \\\\ for the two special characters, and \\u00XX for each byte below 0x20. Copy UTF-8 bytes as they are',
            Run = function(Test: Test)
                local Text: string = 'say "hi" \\ \n\t\1\0 \195\169 \226\130\172'
                local Result: string = Encode(Test, { Text }, "a text with special characters")

                Test:Equal(string.find(Result, "%c"), nil, "the position of the first raw control character")
                Test:Equal(
                    Read(Test, Result, "a text with special characters")[1],
                    Text,
                    "the text after both conversions"
                )
            end,
        },
        {
            Name = "keeps numbers exact",
            Level = "Strict",
            Expect = "0.1, 1/3, -1.5e300 and 9007199254740991 come back with the same value",
            Fix = "Write the shortest text that gives the same double, or use %.17g. The formats %f and %.14g lose digits",
            Run = function(Test: Test)
                for _, Value: number in { 0.1, 1 / 3, -1.5e300, 9007199254740991 } do
                    Test:Equal(
                        Read(Test, Encode(Test, { Value }, tostring(Value)), tostring(Value))[1],
                        Value,
                        `the number {Value} after both conversions`
                    )
                end
            end,
        },
        {
            Name = "keeps empty lists and empty objects apart",
            Level = "Strict",
            Expect = "json.array() gives [] and json.object() gives {}",
            Fix = "Mark the tables of json.array and json.object, and read the mark in json.encode. An empty Luau table alone does not show its kind",
            Run = function(Test: Test)
                local List, Object = Test:Need("json.array"), Test:Need("json.object")

                Test:Equal(Compact(Encode(Test, List(), "json.array()")), "[]", "the JSON text of json.array()")
                Test:Equal(Compact(Encode(Test, Object(), "json.object()")), "{}", "the JSON text of json.object()")
            end,
        },
        {
            Name = "json.encodePretty writes the same data on several lines",
            Level = "Strict",
            Expect = "the text has line breaks, and HttpService:JSONDecode gives the same data back",
            Fix = "Use one encoder for both functions, and add only spaces and line breaks between the parts",
            Run = function(Test: Test)
                local Pretty, Value: any =
                    Test:Need("json.encodePretty"), {
                        list = { 1, 2 },
                        text = "a b",
                    }
                local Text = Test:Type(
                    Test:Runs("json.encodePretty", Pretty, Value),
                    "string",
                    "the result of json.encodePretty"
                )

                Test:Differs(string.find(Text, "\n", 1, true), nil, "the position of the first line break")
                Test:Same(Read(Test, Text, "the pretty form"), Value, "the data of the pretty form")
            end,
        },
        {
            Name = "json.escape and json.quote write one text",
            Level = "Strict",
            Expect = 'a line break gives \\n, and a"b gives "a\\"b" with json.quote',
            Fix = "Use the text part of the encoder. json.escape returns it without the outer quotation marks, and json.quote with them",
            Run = function(Test: Test)
                local Escape, Quote = Test:Need("json.escape"), Test:Need("json.quote")

                Test:Equal(Test:Runs("json.escape of a line break", Escape, "\n"), "\\n", "the escaped line break")
                Test:Equal(Test:Runs('json.quote of a"b', Quote, 'a"b'), '"a\\"b"', "the text with quotation marks")
            end,
        },
        {
            Name = "refuses a table that contains itself",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "the call raises an error, and the game continues",
            Fix = "Count the depth and raise an error at a limit, such as the 4096 levels of Real. Without a limit, the encoder calls itself until the stack is full, and the client closes",
            Run = function(Test: Test)
                local Loop: { [string]: any } = {}

                Loop.self = Loop
                Test:Rejects("json.encode of a table that contains itself", Test.Target, Loop)
            end,
        },
    },
}

return Definition
