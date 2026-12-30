local Env = require("@finalUNC/Shared/Env")
local ExecutorTypes = require("@finalUNC/ExecutorTypes")
local Regex = require("@finalUNC/Support/Files/Regex")
local Types = require("@finalUNC/Types")

type Test = Types.TestOf<"Regex.new">
type Matcher = (Object: ExecutorTypes.Regex, Text: string) -> unknown
type Replacer = (Object: ExecutorTypes.Regex, Text: string, New: string) -> unknown

local function CheckGroups(Test: Test, Pattern: string, Text: string, Match: string, Groups: { string }): ()
    local Found = Regex.Finds(Test, Test.Target, Pattern, Text, Match)

    for Number: number, v: string in Groups do
        Test:Equal(Found.Group(Number), v, `group {Number} of {Pattern} in {Test.Describe(Text)}`)
    end
end

local Definition: Types.Definition = {
    Name = "Regex.new",
    Category = "Regex",
    Tier = "Optional",
    Purpose = "Compiles a regular expression and returns an object that can match and replace text",
    Signature = "Regex.new(Pattern: string): Regex",
    Cases = {
        {
            Name = "Match finds the first match anywhere in the text",
            Level = "Core",
            Expect = 'd(e+)b finds "deeeb" in "xdeeeb", and colou?r finds "color" in "my color"',
            Fix = "Use a search function: std::regex_search and not std::regex_match, or pcre2_match without PCRE2_ANCHORED",
            Run = function(Test: Test)
                Regex.Finds(Test, Test.Target, "d(e+)b", "xdeeeb", "deeeb")
                Regex.Finds(Test, Test.Target, "colou?r", "my color", "color")
            end,
        },
        {
            Name = "Match returns the groups",
            Level = "Core",
            Expect = "each pair of ( ) gives the text that it matched, in the order of the opening brackets",
            Fix = "Copy all submatches to the result: the full match first, then group 1, group 2 and so on. Push each one with lua_pushlstring",
            Run = function(Test: Test)
                CheckGroups(Test, "d(e+)b", "xdeeeb", "deeeb", { "eee" })
                CheckGroups(Test, "(\\d+)-(\\d+)", "call 555-0199 now", "555-0199", { "555", "0199" })
                CheckGroups(Test, "((a)(b))c", "abc", "abc", { "ab", "a", "b" })
            end,
        },
        {
            Name = "Match returns nil when nothing matches",
            Level = "Core",
            Expect = '^abc$ does not match "xabc" or "abcx"',
            Fix = "Return nil when the search function returns false. Do not return an empty match object, because it is true in an if statement",
            Run = function(Test: Test)
                Regex.Finds(Test, Test.Target, "^abc$", "abc", "abc")
                Regex.Misses(Test, Test.Target, "^abc$", "xabc")
                Regex.Misses(Test, Test.Target, "^abc$", "abcx")
            end,
        },
        {
            Name = "understands syntax that Luau patterns do not have",
            Level = "Core",
            Expect = "alternatives with |, counts such as {3}, repeated groups, and lazy repeats work",
            Fix = "Use a real regular expression engine such as std::regex or PCRE2. Do not convert the pattern to a Luau string pattern",
            Run = function(Test: Test)
                Regex.Finds(Test, Test.Target, "cat|dog", "hotdog", "dog")
                Regex.Finds(Test, Test.Target, "\\d{3}", "ab12345", "123")
                Regex.Finds(Test, Test.Target, "(?:ab)+(c)", "xababc", "ababc")
                Regex.Finds(Test, Test.Target, "a.*?b", "aXbYb", "aXb")
                Regex.Finds(Test, Test.Target, "a.*b", "aXbYb", "aXbYb")
            end,
        },
        {
            Name = "Replace changes a match and keeps other text",
            Level = "Core",
            Expect = "one match changes to the new text, and text without a match comes back as it is",
            Fix = "Return the full text with the replacement in it, not only the changed part. When there is no match, return the input and not nil",
            Run = function(Test: Test)
                Test:Equal(
                    Regex.Replace(Test, Regex.Compile(Test, Test.Target, "-"), "a-b", "+"),
                    "a+b",
                    '"a-b" after the change of - to +'
                )
                Test:Equal(
                    Regex.Replace(Test, Regex.Compile(Test, Test.Target, "x"), "abc", "Z"),
                    "abc",
                    '"abc" after a change of x'
                )
                Test:Equal(
                    Regex.Replace(Test, Regex.Compile(Test, Test.Target, "b"), "abc", ""),
                    "ac",
                    '"abc" after the removal of b'
                )
            end,
        },
        {
            Name = "MatchMany finds all matches in order",
            Level = "Core",
            Expect = '\\d+ finds "1", "22" and "333" in "a1b22c333"',
            Fix = "Continue the search at the end of the last match until there is no more match. Return an array from index 1",
            Run = function(Test: Test)
                Regex.FindsAll(Test, Test.Target, "\\d+", "a1b22c333", { "1", "22", "333" })
                Regex.FindsAll(Test, Test.Target, "(\\w)=(\\d)", "a=1 b=2", { "a=1", "b=2" })
            end,
        },
        {
            Name = "MatchMany returns an empty table when nothing matches",
            Level = "Strict",
            Expect = '\\d+ in "none" gives a table with no items',
            Fix = "Create the result table before the search and always return it. A nil breaks each script that loops over the result",
            Run = function(Test: Test)
                Regex.FindsAll(Test, Test.Target, "\\d+", "none", {})
            end,
        },
        {
            Name = "Replace changes the first match or every match",
            Level = "Strict",
            Expect = 'de+b in "deb deeb" gives "Z deeb" or "Z Z". If the object has ReplaceAll, Replace changes only the first match and ReplaceAll changes all',
            Fix = "Select one behavior and document it: std::regex_constants::format_first_only for the first match, or no flag for all matches",
            Run = function(Test: Test)
                local Object = Regex.Compile(Test, Test.Target, "de+b")
                local Result: string = Regex.Replace(Test, Object, "deb deeb", "Z")
                local ReplaceAll: Replacer? = Env.Read(Object, "ReplaceAll")

                if not ReplaceAll then
                    Test:OneOf(Result, { "Z deeb", "Z Z" }, '"deb deeb" after Replace')
                    Test:Note(
                        `Replace changes {Result == "Z Z" and "every match" or "only the first match"} in this executor`
                    )
                    return
                end

                Test:Equal(Result, "Z deeb", '"deb deeb" after Replace')
                Test:Equal(
                    Test:Runs("Regex:ReplaceAll", ReplaceAll, Object, "deb deeb", "Z"),
                    "Z Z",
                    '"deb deeb" after ReplaceAll'
                )
            end,
        },
        {
            Name = "Replace puts groups into the new text",
            Level = "Strict",
            Expect = '(\\w+)-(\\w+) with the replacement $2-$1 changes "ab-cd" to "cd-ab"',
            Fix = "Expand $1 to $9 in the replacement. std::regex_replace does this with the default format, so do not use a literal replacement",
            Run = function(Test: Test)
                Test:Equal(
                    Regex.Replace(Test, Regex.Compile(Test, Test.Target, "(\\w+)-(\\w+)"), "ab-cd", "$2-$1"),
                    "cd-ab",
                    '"ab-cd" with the groups exchanged'
                )
            end,
        },
        {
            Name = "group numbers stay correct",
            Level = "Strict",
            Expect = "an unused group keeps its number and has no text, and (?: ) has no number",
            Fix = "For a submatch with matched == false, push nil or false and keep the index of the next group. Do not change (?: to ( before you compile the pattern",
            Run = function(Test: Test)
                CheckGroups(Test, "(a)?(b)", "b", "b", { "", "b" })
                CheckGroups(Test, "(a)|(b)", "b", "b", { "", "b" })
                CheckGroups(Test, "(?:x)(a)\\1", "xaa", "xaa", { "a" })
            end,
        },
        {
            Name = "follows the ECMAScript rules for anchors, case and line breaks",
            Level = "Strict",
            Expect = "\\b is a word edge, (?= ) looks ahead, letters match by case, and a dot does not match a line break",
            Fix = "Use the ECMAScript grammar with no extra flags. Do not turn on icase or dotall for the user",
            Run = function(Test: Test)
                Regex.Finds(Test, Test.Target, "\\bcat\\b", "a cat!", "cat")
                Regex.Misses(Test, Test.Target, "\\bcat\\b", "concatenate")
                Test:Equal(
                    Regex.Replace(Test, Regex.Compile(Test, Test.Target, "foo(?=bar)"), "foobaz foobar", "Z"),
                    "foobaz Zbar",
                    '"foobaz foobar" after the change of foo before bar'
                )
                Regex.Misses(Test, Test.Target, "abc", "ABC")
                Regex.Misses(Test, Test.Target, "a.b", "a\nb")
            end,
        },
        {
            Name = "refuses invalid patterns",
            Level = "Strict",
            Expect = "eight patterns with a syntax error raise an error in Regex.new, or at the latest in Match",
            Fix = "Catch std::regex_error, or check the error code of pcre2_compile, then call luaL_error. A C++ exception that leaves the function closes the client",
            Run = function(Test: Test)
                for _, Pattern: string in { "(abc", "abc)", "[a", "*a", "a{2,1}", "a\\", "(?", "[b-a]" } do
                    Test:Rejects(`the pattern {Pattern}`, function(): ...unknown
                        return Test.Target(Pattern):Match("abc")
                    end)
                end
            end,
        },
        {
            Name = "reads the text after a zero byte",
            Level = "Strict",
            Expect = "b is found in the three bytes a, 0, b, and a.b matches all three",
            Fix = "Search between two pointers, or pass the length to the engine. c_str() and strlen end the text at the first zero byte",
            Run = function(Test: Test)
                Regex.Finds(Test, Test.Target, "b", "a\0b", "b")
                Regex.Finds(Test, Test.Target, "a.b", "a\0b", "a\0b")
            end,
        },
        {
            Name = "one object works many times",
            Level = "Strict",
            Expect = "the same call gives the same match three times, and other text gives its own result",
            Fix = "Start each search at the beginning of the text. Do not save a position in the object, as lastIndex in JavaScript does",
            Run = function(Test: Test)
                local Object = Regex.Compile(Test, Test.Target, "\\d+")

                for Turn: number, Text: string in { "a12b345", "a12b345", "a12b345", "7", "none" } do
                    local Found = Regex.Match(Test, Object, Text)

                    Test:Equal(Found and Found.Text, string.match(Text, "%d+"), `the match of call {Turn}`)
                end
            end,
        },
        {
            Name = "Test tells if the pattern matches",
            Level = "Strict",
            Expect = '\\d+ gives true for "a1" and false for "a", if the object has a Test method',
            Fix = "Return the result of the search as a boolean, for a match anywhere in the text",
            Run = function(Test: Test)
                local Object = Regex.Compile(Test, Test.Target, "\\d+")
                local Matches: Matcher = Env.Read(Object, "Test")
                    or Test:Skip(
                        "the Regex object of this executor has no Test method, which only some executors document"
                    )

                Test:True(Test:Runs("Regex:Test", Matches, Object, "a1"), 'the result of Test for "a1"')
                Test:False(Test:Runs("Regex:Test", Matches, Object, "a"), 'the result of Test for "a"')
            end,
        },
    },
}

return Definition
