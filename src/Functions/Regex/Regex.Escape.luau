local Regex = require("@finalUNC/Support/Files/Regex")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"Regex.Escape">

local function Escape(Test: Test, Text: string): string
    local What: string = `Regex.Escape of {Test.Describe(Text)}`

    return Test:Type(Test:Runs(What, Test.Target, Text), "string", `the result of {What}`)
end

local Definition: Types.Definition = {
    Name = "Regex.Escape",
    Category = "Regex",
    Tier = "Optional",
    Aliases = { "Regex.escape" },
    Purpose = "Puts a backslash before each special character, so a pattern matches the text exactly",
    Signature = "Regex.Escape(Text: string): string",
    Cases = {
        {
            Name = "puts a backslash before special characters",
            Level = "Core",
            Expect = "a.b*c gives a\\.b\\*c",
            Fix = "Use a backslash and not the % of Luau patterns. Read the text one time from start to end, so that you do not escape your own backslashes",
            Run = function(Test: Test)
                Test:Equal(Escape(Test, "a.b*c"), "a\\.b\\*c", "the escaped text")
            end,
        },
        {
            Name = "gives a pattern that matches only the text",
            Level = "Core",
            Expect = 'the escaped text of a.b*c matches "a.b*c" and does not match "axb*c"',
            Fix = "Escape . and *, and return the full pattern text. The result must be legal input for Regex.new",
            Run = function(Test: Test)
                local New, Pattern: string = Test:Need("Regex.new"), Escape(Test, "a.b*c")

                Regex.Finds(Test, New, Pattern, "a.b*c", "a.b*c")
                Regex.Misses(Test, New, Pattern, "axb*c")
            end,
        },
        {
            Name = "escapes each of the 14 special characters",
            Level = "Core",
            Expect = "\\ ^ $ . | ? * + ( ) [ ] { } each match themselves between two letters",
            Fix = "Add the missing character to the list. An opening [ or { that is not escaped changes the text after it",
            Run = function(Test: Test)
                local New = Test:Need("Regex.new")

                for Character: string in string.gmatch("\\^$.|?*+()[]{}", ".") do
                    local Pattern: string = `x{Escape(Test, Character)}y`

                    Regex.Finds(Test, New, Pattern, `x{Character}y`, `x{Character}y`)
                    Regex.Misses(Test, New, Pattern, "xy")
                end
            end,
        },
        {
            Name = "does not change letters, digits and _",
            Level = "Core",
            Expect = "dwsb1_AZ09 comes back without a change",
            Fix = "Escape only the special characters. A backslash gives \\d, \\w, \\s, \\b and \\1 another meaning",
            Run = function(Test: Test)
                Test:Equal(Escape(Test, "dwsb1_AZ09"), "dwsb1_AZ09", "the escaped text")
            end,
        },
        {
            Name = "escapes a full pattern",
            Level = "Strict",
            Expect = "the text ^(a|b)[c]{2}\\d+$? is found inside << >> as plain text",
            Fix = "Escape the backslash too, and escape it in the same pass as the other characters. If you do it last, the new backslashes are escaped again",
            Run = function(Test: Test)
                local Text: string = "^(a|b)[c]{2}\\d+$?"

                Regex.Finds(Test, Test:Need("Regex.new"), Escape(Test, Text), `<<{Text}>>`, Text)
            end,
        },
        {
            Name = "gives an empty string for an empty string",
            Level = "Strict",
            Expect = "no text gives no pattern, without an error",
            Fix = "Return an empty string when the length is 0. Do not treat an empty string as a missing argument",
            Run = function(Test: Test)
                Test:Equal(Escape(Test, ""), "", "the escaped text")
            end,
        },
        {
            Name = "keeps the text after a zero byte",
            Level = "Strict",
            Expect = "the four bytes a, 0, ., b give a pattern that starts with a, still has the zero byte, and ends with \\.b",
            Fix = "Use the length from luaL_checklstring for the loop, and push the result with lua_pushlstring. strlen stops at the zero byte",
            Run = function(Test: Test)
                local Pattern: string = Escape(Test, "a\0.b")

                Test:Equal(string.sub(Pattern, 1, 1), "a", "the first character of the pattern")
                Test:Equal(string.sub(Pattern, -3), "\\.b", "the last 3 characters of the pattern")

                if #Pattern < 5 then
                    Test:Fail(
                        "the length of the pattern",
                        "5 or more, because the zero byte is a part of it",
                        tostring(#Pattern)
                    )
                end
            end,
        },
    },
}

return Definition
