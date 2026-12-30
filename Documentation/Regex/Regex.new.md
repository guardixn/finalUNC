# Regex.new

Compiles a regular expression and returns an object that finds and replaces text. Use it when Luau patterns are not enough, for example for alternatives with `|` or for counts such as `{3}`.

**Optional** | [Regex](../README.md#regex)

> [!NOTE]
> UNC and sUNC do not describe this library. Potassium, Saiko, Ninja and Orion have it, and they agree on the names but not on all results.

## Syntax

```luau
Regex.new(Pattern: string): Regex
```

## Example

```luau
local Pair = Regex.new([[(\w+)-(\w+)]])
local Number = Regex.new([[\d+]])

print(Pair:Replace("ab-cd", "$2-$1")) --> cd-ab
print(#Number:MatchMany("a1b22c333")) --> 3
print(Number:Match("none")) --> nil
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

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"Regex.new"}}
```

**Core checks (6)**

<details>
<summary>Match finds the first match anywhere in the text</summary>

**Expected:** d(e+)b finds "deeeb" in "xdeeeb", and colou?r finds "color" in "my color"

**How to fix:** Use a search function: std::regex\_search and not std::regex\_match, or pcre2\_match without PCRE2\_ANCHORED

</details>
<details>
<summary>Match returns the groups</summary>

**Expected:** each pair of ( ) gives the text that it matched, in the order of the opening brackets

**How to fix:** Copy all submatches to the result: the full match first, then group 1, group 2 and so on. Push each one with lua\_pushlstring

</details>
<details>
<summary>Match returns nil when nothing matches</summary>

**Expected:** ^abc$ does not match "xabc" or "abcx"

**How to fix:** Return nil when the search function returns false. Do not return an empty match object, because it is true in an if statement

</details>
<details>
<summary>understands syntax that Luau patterns do not have</summary>

**Expected:** alternatives with |, counts such as {3}, repeated groups, and lazy repeats work

**How to fix:** Use a real regular expression engine such as std::regex or PCRE2. Do not convert the pattern to a Luau string pattern

</details>
<details>
<summary>Replace changes a match and keeps other text</summary>

**Expected:** one match changes to the new text, and text without a match comes back as it is

**How to fix:** Return the full text with the replacement in it, not only the changed part. When there is no match, return the input and not nil

</details>
<details>
<summary>MatchMany finds all matches in order</summary>

**Expected:** \d+ finds "1", "22" and "333" in "a1b22c333"

**How to fix:** Continue the search at the end of the last match until there is no more match. Return an array from index 1

</details>

**Edge cases (9)**

<details>
<summary>MatchMany returns an empty table when nothing matches</summary>

**Expected:** \d+ in "none" gives a table with no items

**How to fix:** Create the result table before the search and always return it. A nil breaks each script that loops over the result

</details>
<details>
<summary>Replace changes the first match or every match</summary>

**Expected:** de+b in "deb deeb" gives "Z deeb" or "Z Z". If the object has ReplaceAll, Replace changes only the first match and ReplaceAll changes all

**How to fix:** Select one behavior and document it: std::regex\_constants::format\_first\_only for the first match, or no flag for all matches

</details>
<details>
<summary>Replace puts groups into the new text</summary>

**Expected:** (\w+)-(\w+) with the replacement $2-$1 changes "ab-cd" to "cd-ab"

**How to fix:** Expand $1 to $9 in the replacement. std::regex\_replace does this with the default format, so do not use a literal replacement

</details>
<details>
<summary>group numbers stay correct</summary>

**Expected:** an unused group keeps its number and has no text, and (?: ) has no number

**How to fix:** For a submatch with matched == false, push nil or false and keep the index of the next group. Do not change (?: to ( before you compile the pattern

</details>
<details>
<summary>follows the ECMAScript rules for anchors, case and line breaks</summary>

**Expected:** \b is a word edge, (?= ) looks ahead, letters match by case, and a dot does not match a line break

**How to fix:** Use the ECMAScript grammar with no extra flags. Do not turn on icase or dotall for the user

</details>
<details>
<summary>refuses invalid patterns</summary>

**Expected:** eight patterns with a syntax error raise an error in Regex.new, or at the latest in Match

**How to fix:** Catch std::regex\_error, or check the error code of pcre2\_compile, then call luaL\_error. A C++ exception that leaves the function closes the client

</details>
<details>
<summary>reads the text after a zero byte</summary>

**Expected:** b is found in the three bytes a, 0, b, and a.b matches all three

**How to fix:** Search between two pointers, or pass the length to the engine. c\_str() and strlen end the text at the first zero byte

</details>
<details>
<summary>one object works many times</summary>

**Expected:** the same call gives the same match three times, and other text gives its own result

**How to fix:** Start each search at the beginning of the text. Do not save a position in the object, as lastIndex in JavaScript does

</details>
<details>
<summary>Test tells if the pattern matches</summary>

**Expected:** \d+ gives true for "a1" and false for "a", if the object has a Test method

**How to fix:** Return the result of the search as a boolean, for a match anywhere in the text

</details>
<!-- checks:end -->

## See also

- [Regex.Escape](Regex.Escape.md) makes plain text safe for a pattern
