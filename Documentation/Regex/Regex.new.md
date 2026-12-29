# Regex.new

Compiles a regular expression and returns an object that finds and replaces text. Use it when Luau patterns are not enough, for example for alternatives with `|` or for counts such as `{3}`.

**Optional** | Regex

> [!NOTE]
> UNC and sUNC do not describe this library. Potassium, Saiko, Ninja and Orion have it, and they agree on the names but not on all results.

## Syntax

```luau
Regex.new(Pattern: string): Regex
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Pattern` | `string` | The pattern in ECMAScript (JavaScript) syntax. In a Luau string, write each backslash two times, or use `[[ ]]`. |

## Returns

A `Regex` object with these methods:

| Name | Type | Description |
| --- | --- | --- |
| `Match(Text)` | match or nil | The first match anywhere in the text. |
| `MatchMany(Text)` | `{any}` | All matches that do not overlap, in order. Without a match, the table is empty. |
| `Replace(Text, New)` | `string` | The text with a match replaced. `$1` to `$9` in `New` stand for the groups. |

Saiko also has `Test(Text)`, which returns a boolean, and `ReplaceAll(Text, New)`.

## Behavior

This syntax works in all executors: `.`, classes such as `[a-z]`, `\d \w \s \b`, `^`, `$`, `( )`, `(?: )`, `|`, `* + ? {n} {n,m}` and their lazy forms, `\1`, and `(?= )`.

The result of `Match` differs:

| Executor | Full match | First group |
| --- | --- | --- |
| Orion | `Result.Captures[1]` | `Result.Captures[2]` |
| Saiko | The first return value | The second return value |
| Potassium | A match object without documented fields | Not documented |
| Other libraries | `Result.Captures[0]` | `Result.Captures[1]` |

- A group that took no part in the match keeps its place. Its value is nil, `false` or an empty string.
- `MatchMany` returns strings in Saiko, Ninja and Orion, and match objects in Potassium.
- `Replace` changes the first match in Potassium and Saiko, and every match in Ninja and Orion.
- Not defined: `^` and `$` in text with line breaks, look-behind, named groups, flags such as `(?i)`, UTF-8 text, and matches without characters.

> [!WARNING]
> Patterns such as `(a+)+$` can stop the client for a very long time on long text.

## Errors

A pattern with a syntax error, such as `(abc`, raises an error in `Regex.new`, or at the latest in the first `Match`.

## Example

```luau
local Pair = Regex.new([[(\w+)-(\w+)]])
local Number = Regex.new([[\d+]])

print(Pair:Replace("ab-cd", "$2-$1")) --> cd-ab
print(#Number:MatchMany("a1b22c333")) --> 3
print(Number:Match("none")) --> nil
```

## Notes for executor developers

`std::regex` with its default grammar is the simplest engine. PCRE2 is faster and has limits for time and memory.

1. Compile in `try` and `catch`. For `std::regex_error`, destroy the object and then call `luaL_error`.
2. Search between two pointers, so that a zero byte in the text is normal data.
3. Push the groups from 1 to the number of groups in the pattern. For `matched == false`, push nil or `false` and keep the place.
4. Free the compiled object in the destructor of `lua_newuserdatadtor`.

Usual mistakes:

- `std::regex_match` replaces `std::regex_search`, so the pattern must match the full text.
- `(?:` becomes `(` before the compile step, and all later group numbers are wrong.
- `c_str()` ends the text at the first zero byte.
- The object keeps the position of the last match, as `lastIndex` in JavaScript. The second call then gives another result.
- The MSVC version of `std::regex` calls itself for repeated groups, and long text can fill the stack. Limit the length, or use PCRE2.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| Match finds the first match anywhere in the text | Core | d(e+)b finds "deeeb" in "xdeeeb", and colou?r finds "color" in "my color" | Use a search function: std::regex_search and not std::regex_match, or pcre2_match without PCRE2_ANCHORED |
| Match returns the groups | Core | each pair of ( ) gives the text that it matched, in the order of the opening brackets | Copy all submatches to the result: the full match first, then group 1, group 2 and so on. Push each one with lua_pushlstring |
| Match returns nil when nothing matches | Core | ^abc$ does not match "xabc" or "abcx" | Return nil when the search function returns false. Do not return an empty match object, because it is true in an if statement |
| understands syntax that Luau patterns do not have | Core | alternatives with \|, counts such as {3}, repeated groups, and lazy repeats work | Use a real regular expression engine such as std::regex or PCRE2. Do not convert the pattern to a Luau string pattern |
| Replace changes a match and keeps other text | Core | one match changes to the new text, and text without a match comes back as it is | Return the full text with the replacement in it, not only the changed part. When there is no match, return the input and not nil |
| MatchMany finds all matches in order | Core | \d+ finds "1", "22" and "333" in "a1b22c333" | Continue the search at the end of the last match until there is no more match. Return an array from index 1 |
| MatchMany returns an empty table when nothing matches | Strict | \d+ in "none" gives a table with no items | Create the result table before the search and always return it. A nil breaks each script that loops over the result |
| Replace changes the first match or every match | Strict | de+b in "deb deeb" gives "Z deeb" or "Z Z". If the object has ReplaceAll, Replace changes only the first match and ReplaceAll changes all | Select one behavior and document it: std::regex_constants::format_first_only for the first match, or no flag for all matches |
| Replace puts groups into the new text | Strict | (\w+)-(\w+) with the replacement $2-$1 changes "ab-cd" to "cd-ab" | Expand $1 to $9 in the replacement. std::regex_replace does this with the default format, so do not use a literal replacement |
| group numbers stay correct | Strict | an unused group keeps its number and has no text, and (?: ) has no number | For a submatch with matched == false, push nil or false and keep the index of the next group. Do not change (?: to ( before you compile the pattern |
| follows the ECMAScript rules for anchors, case and line breaks | Strict | \b is a word edge, (?= ) looks ahead, letters match by case, and a dot does not match a line break | Use the ECMAScript grammar with no extra flags. Do not turn on icase or dotall for the user |
| refuses invalid patterns | Strict | eight patterns with a syntax error raise an error in Regex.new, or at the latest in Match | Catch std::regex_error, or check the error code of pcre2_compile, then call luaL_error. A C++ exception that leaves the function closes the client |
| reads the text after a zero byte | Strict | b is found in the three bytes a, 0, b, and a.b matches all three | Search between two pointers, or pass the length to the engine. c_str() and strlen end the text at the first zero byte |
| one object works many times | Strict | the same call gives the same match three times, and other text gives its own result | Start each search at the beginning of the text. Do not save a position in the object, as lastIndex in JavaScript does |
| Test tells if the pattern matches | Strict | \d+ gives true for "a1" and false for "a", if the object has a Test method | Return the result of the search as a boolean, for a match anywhere in the text |
<!-- checks:end -->

## See also

- [Regex.Escape](Regex.Escape.md) makes plain text safe for a pattern
