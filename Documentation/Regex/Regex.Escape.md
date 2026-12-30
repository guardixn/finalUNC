# Regex.Escape

Puts a backslash before each character that has a special meaning in a regular expression. Use it to put plain text, such as the input of a user, into a pattern for [Regex.new](Regex.new.md).

**Optional** | [Regex](../README.md#regex) | Also named `Regex.escape`

> [!NOTE]
> UNC and sUNC do not describe this library. Potassium, Saiko and Orion have this function.

## Syntax

```luau
Regex.Escape(Text: string): string
```

## Example

```luau
local Search = "a.b*c"
local Finder = Regex.new(Regex.Escape(Search))

print(Regex.Escape(Search)) --> a\.b\*c
print(Finder:Match("x a.b*c x") ~= nil) --> true
print(Finder:Match("axb*c")) --> nil
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The text to escape. Call the function with a dot, not with a colon. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Pattern` | `string` | A pattern that matches exactly `Text`. |

## Behavior

- These characters get a backslash: `\ ^ $ . | ? * + ( ) [ ] { }`.
- Letters, digits and `_` stay as they are.
- Some executors also escape a space, `-`, `/` or `#`. Use the result only as a pattern, and do not compare it with a fixed text.
- An empty string gives an empty string.

## Errors

A missing argument, or one that is not a string, raises an error.

## How to build it

Read the text one time from start to end. For each character of the list, write a backslash and then the character. Take the length from `luaL_checklstring`.

Usual mistakes:

- The backslash is escaped in a second pass. The new backslashes are then escaped too, and `.` becomes `\\.`.
- `%` is used, as in Luau patterns. A regular expression has no such escape.
- Every character gets a backslash. `d` becomes `\d`, which matches any digit.
- `[` or `{` is missing in the list.
- `strchr(List, Character)` finds the end of the list for a zero byte. Check for zero first.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Regex.Escape"}}
```

**Core checks (4)**

<details>
<summary>puts a backslash before special characters</summary>

**Expected:** a.b\*c gives a\.b\\*c

**How to fix:** Use a backslash and not the % of Luau patterns. Read the text one time from start to end, so that you do not escape your own backslashes

</details>
<details>
<summary>gives a pattern that matches only the text</summary>

**Expected:** the escaped text of a.b\*c matches "a.b\*c" and does not match "axb\*c"

**How to fix:** Escape . and \*, and return the full pattern text. The result must be legal input for Regex.new

</details>
<details>
<summary>escapes each of the 14 special characters</summary>

**Expected:** \ ^ $ . | ? \* + ( ) \[ \] { } each match themselves between two letters

**How to fix:** Add the missing character to the list. An opening \[ or { that is not escaped changes the text after it

</details>
<details>
<summary>does not change letters, digits and _</summary>

**Expected:** dwsb1\_AZ09 comes back without a change

**How to fix:** Escape only the special characters. A backslash gives \d, \w, \s, \b and \1 another meaning

</details>

**Edge cases (3)**

<details>
<summary>escapes a full pattern</summary>

**Expected:** the text ^(a|b)\[c\]{2}\d+$? is found inside \<\< \>\> as plain text

**How to fix:** Escape the backslash too, and escape it in the same pass as the other characters. If you do it last, the new backslashes are escaped again

</details>
<details>
<summary>gives an empty string for an empty string</summary>

**Expected:** no text gives no pattern, without an error

**How to fix:** Return an empty string when the length is 0. Do not treat an empty string as a missing argument

</details>
<details>
<summary>keeps the text after a zero byte</summary>

**Expected:** the four bytes a, 0, ., b give a pattern that starts with a, still has the zero byte, and ends with \.b

**How to fix:** Use the length from luaL\_checklstring for the loop, and push the result with lua\_pushlstring. strlen stops at the zero byte

</details>
<!-- checks:end -->

## See also

- [Regex.new](Regex.new.md) compiles the pattern
