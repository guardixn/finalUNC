local Types = require("@finalUNC/Types")
local Values = require("@finalUNC/Shared/Values")

type Test = Types.TestOf<"json.decode">

local Damaged: { string } = { "", "{", "[1,2", '"a', "[1] x", '{"a" 1}', "nil" }
local Relaxed: { string } = { "[1,]", "{a:1}", "'a'", "01", '["\\x"]' }

local Numbers: { [string]: number } = {
    ["-0.5"] = -0.5,
    ["1E2"] = 100,
    ["25e-1"] = 2.5,
    ["9007199254740991"] = 9007199254740991,
}

local function Decode(Test: Test, Text: string): any
    return Test:Runs(`json.decode of {Test.Describe(Text)}`, Test.Target, Text)
end

local function Refuse(Test: Test, Texts: { string }): ()
    for _, Text: string in Texts do
        Test:Rejects(`json.decode of {Test.Describe(Text)}`, Test.Target, Text)
    end
end

local function IsNull(Test: Test, Value: unknown): boolean
    local Check: ((Value: unknown) -> unknown)? = Test:Has("json.isNull")

    return Value == nil or Check ~= nil and Check(Value) == true
end

local Definition: Types.Definition = {
    Name = "json.decode",
    Category = "Encoding",
    Tier = "Optional",
    Aliases = { "json.parse" },
    Purpose = "Converts JSON text to a Luau value",
    Signature = "json.decode(Text: string, Options: any?): any",
    Cases = {
        {
            Name = "reads nested lists and objects (RFC 8259)",
            Level = "Core",
            Expect = '{"a":[1,2,{"b":true}],"c":"x\\u0041"} gives a[1] = 1, a[2] = 2, a[3].b = true and c = "xA". The check uses a random number for 2 and a random text for x',
            Fix = "Create one table for each [ and each {. Lists start at index 1, and object keys are texts",
            Run = function(Test: Test)
                local Number: number, Text: string = Values.RandomNumber(), Test:Random()
                local Value = Test:Type(
                    Decode(Test, `\{"a":[1,{Number},\{"b":true}],"c":"{Text}\\u0041"}`),
                    "table",
                    "the result"
                )
                local List = Test:Type(Value.a, "table", "the value of a")

                Test:Equal(#List, 3, "the length of a")
                Test:Equal(List[1], 1, "a[1]")
                Test:Equal(List[2], Number, "a[2]")
                Test:Equal(Test:Type(List[3], "table", "a[3]").b, true, "a[3].b")
                Test:Equal(Value.c, `{Text}A`, "c")
            end,
        },
        {
            Name = "reads single values and spaces (RFC 8259 section 2)",
            Level = "Core",
            Expect = '5, true, false and "a" are complete JSON texts, also with spaces and line breaks around them',
            Fix = "Parse one value of any type at the top level, and skip space, tab, CR and LF before and after it",
            Run = function(Test: Test)
                Test:Equal(Decode(Test, "5"), 5, "the value of 5")
                Test:Equal(Decode(Test, " true\n"), true, "the value of true")
                Test:Equal(Decode(Test, "\tfalse\r\n"), false, "the value of false")
                Test:Equal(Decode(Test, '"a"'), "a", 'the value of "a"')
            end,
        },
        {
            Name = "refuses text that is not JSON (RFC 8259)",
            Level = "Core",
            Expect = "an empty text, cut text, extra text, a missing colon and the word nil raise an error",
            Fix = "Check that only spaces remain after the first value, and raise an error with luaL_error for each other character",
            Run = function(Test: Test)
                Refuse(Test, Damaged)
            end,
        },
        {
            Name = "refuses the relaxed syntax of other languages (RFC 8259)",
            Level = "Strict",
            Expect = "a comma before ], a key without quotation marks, single quotation marks, a number that starts with 0 and the escape \\x raise an error",
            Fix = "Turn off the options of your parser for JSON5 or JavaScript syntax. The RFC allows a parser to accept more, but the text then fails in every other program",
            Run = function(Test: Test)
                Refuse(Test, Relaxed)
            end,
        },
        {
            Name = "keeps the place of null",
            Level = "Strict",
            Expect = "null gives nil or json.null, and [1,null,3] still has 3 at index 3",
            Fix = "Give each item of a list its own index. If null becomes nil, add 1 to the index and store nothing",
            Run = function(Test: Test)
                local List = Test:Type(Decode(Test, "[1,null,3]"), "table", "the list")

                Test:True(IsNull(Test, (Decode(Test, "null"))), "null gives nil or json.null")
                Test:True(IsNull(Test, List[2]), "the second item is nil or json.null")
                Test:Equal(List[3], 3, "the third item")
            end,
        },
        {
            Name = "reads all escapes (RFC 8259 section 7)",
            Level = "Strict",
            Expect = "\\n, \\t, \\/ and \\\\ give one byte each, \\u0000 gives a zero byte, and \\uD83D\\uDE00 gives one emoji of 4 bytes",
            Fix = "Write \\uXXXX as UTF-8. Join a high and a low surrogate to one code point first, and push the text with lua_pushlstring",
            Run = function(Test: Test)
                Test:Equal(Decode(Test, '"\\n\\t\\/\\\\\\""'), '\n\t/\\"', "the short escapes")
                Test:Equal(Decode(Test, '"a\\u0000b"'), "a\0b", "the text with a zero byte")
                Test:Equal(
                    Decode(Test, '"\\u20AC\\uD83D\\uDE00"'),
                    "\226\130\172\240\159\152\128",
                    "the euro sign and the emoji"
                )
            end,
        },
        {
            Name = "reads all number forms (RFC 8259 section 6)",
            Level = "Strict",
            Expect = "-0.5, 1E2, 25e-1 and 9007199254740991 give the exact numbers",
            Fix = "Convert the text with strtod or std::from_chars to a double. A 32-bit integer or a float loses digits",
            Run = function(Test: Test)
                for Text: string, Want: number in Numbers do
                    Test:Equal(Decode(Test, Text), Want, `the number {Text}`)
                end
            end,
        },
        {
            Name = "json.unescape reads one text",
            Level = "Strict",
            Expect = "\\u20AC gives the 3 bytes of the euro sign, with and without quotation marks",
            Fix = "Use the text part of the parser. Remove the outer quotation marks only when both are there",
            Run = function(Test: Test)
                local Unescape = Test:Need("json.unescape")

                Test:Equal(
                    Test:Runs("json.unescape", Unescape, "\\u20AC"),
                    "\226\130\172",
                    "the text without quotation marks"
                )
                Test:Equal(
                    Test:Runs("json.unescape", Unescape, '"\\u20AC"'),
                    "\226\130\172",
                    "the text with quotation marks"
                )
            end,
        },
        {
            Name = "survives 100000 open brackets",
            Level = "Strict",
            OptIn = "Crash",
            Expect = "100000 times [ raises an error, and the game continues",
            Fix = "Count the depth and raise an error at a limit, such as the 4096 levels of Real. A parser that calls itself for each bracket fills the stack, and the client closes",
            Run = function(Test: Test)
                Test:Rejects("json.decode of 100000 open brackets", Test.Target, string.rep("[", 100000))
            end,
        },
    },
}

return Definition
