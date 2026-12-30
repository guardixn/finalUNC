# json.decode

Converts JSON text to a Luau value. Use it for replies of web services and for saved settings.

**Optional** | [Encoding](../README.md#encoding) | Also named `json.parse`

> [!NOTE]
> Real documents this library, and Kawaii has the same names. In other executors, use `HttpService:JSONDecode`.

## Syntax

```luau
json.decode(Text: string, Options: any?): any
```

## Example

```luau
local Reply = '{"user":{"name":"Builder","tags":["a","b"]},"online":false}'
local Data = json.decode(Reply)

print(Data.user.name, #Data.user.tags) --> Builder 2
print(Data.online) --> false
print((pcall(json.decode, "[1] x"))) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | One complete JSON value. Spaces and line breaks around it are legal. |
| `Options` | `any?` | Real accepts a table with `useNull` and `maxDepth`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Value` | `any` | A table, string, number or boolean. `null` gives `json.null` in Real. |

## Behavior

- A list starts at index 1.
- `null` keeps its place in a list: in `[1,null,3]`, the number 3 is at index 3.
- `json.isNull(Value)` tells if a value is `json.null`. It gives false for nil.
- `\uXXXX` becomes UTF-8, and two surrogates become one character.
- `json.unescape(Text)` reads the inside of one JSON text, with or without its quotation marks.

## Errors

| When | What happens |
| --- | --- |
| The text is not valid JSON, or it is cut | An error |
| Characters remain after the value | An error |
| The text is deeper than the limit | An error. Real allows up to 4096 levels |

## How to build it

1. Skip spaces, then parse one value of any type.
2. Skip spaces again. Raise an error if a character remains.
3. Convert numbers with `strtod` or `std::from_chars` to a double.
4. Push texts with `lua_pushlstring`, because `\u0000` is legal.

> [!WARNING]
> Limit the depth. A text of 100000 open brackets fills the stack of a parser that calls itself, and the client closes.

If you mark the tables, keep the mark out of the visible keys. A script that loops over the result must see only the data.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"json.decode"}}
```

**Core checks (3)**

<details>
<summary>reads nested lists and objects (RFC 8259)</summary>

**Expected:** {"a":\[1,2,{"b":true}\],"c":"x\u0041"} gives a\[1\] = 1, a\[2\] = 2, a\[3\].b = true and c = "xA". The check uses a random number for 2 and a random text for x

**How to fix:** Create one table for each \[ and each {. Lists start at index 1, and object keys are texts

</details>
<details>
<summary>reads single values and spaces (RFC 8259 section 2)</summary>

**Expected:** 5, true, false and "a" are complete JSON texts, also with spaces and line breaks around them

**How to fix:** Parse one value of any type at the top level, and skip space, tab, CR and LF before and after it

</details>
<details>
<summary>refuses text that is not JSON (RFC 8259)</summary>

**Expected:** an empty text, cut text, extra text, a missing colon and the word nil raise an error

**How to fix:** Check that only spaces remain after the first value, and raise an error with luaL\_error for each other character

</details>

**Edge cases (6)**

<details>
<summary>refuses the relaxed syntax of other languages (RFC 8259)</summary>

**Expected:** a comma before \], a key without quotation marks, single quotation marks, a number that starts with 0 and the escape \x raise an error

**How to fix:** Turn off the options of your parser for JSON5 or JavaScript syntax. The RFC allows a parser to accept more, but the text then fails in every other program

</details>
<details>
<summary>keeps the place of null</summary>

**Expected:** null gives nil or json.null, and \[1,null,3\] still has 3 at index 3

**How to fix:** Give each item of a list its own index. If null becomes nil, add 1 to the index and store nothing

</details>
<details>
<summary>reads all escapes (RFC 8259 section 7)</summary>

**Expected:** \n, \t, \/ and \\ give one byte each, \u0000 gives a zero byte, and \uD83D\uDE00 gives one emoji of 4 bytes

**How to fix:** Write \uXXXX as UTF-8. Join a high and a low surrogate to one code point first, and push the text with lua\_pushlstring

</details>
<details>
<summary>reads all number forms (RFC 8259 section 6)</summary>

**Expected:** -0.5, 1E2, 25e-1 and 9007199254740991 give the exact numbers

**How to fix:** Convert the text with strtod or std::from\_chars to a double. A 32-bit integer or a float loses digits

</details>
<details>
<summary>json.unescape reads one text</summary>

**Expected:** \u20AC gives the 3 bytes of the euro sign, with and without quotation marks

**How to fix:** Use the text part of the parser. Remove the outer quotation marks only when both are there

</details>
<details>
<summary>survives 100000 open brackets</summary>

**Expected:** 100000 times \[ raises an error, and the game continues

**How to fix:** Count the depth and raise an error at a limit, such as the 4096 levels of Real. A parser that calls itself for each bracket fills the stack, and the client closes

</details>
<!-- checks:end -->

## See also

- [json.decodeSafe](json.decodeSafe.md) returns false in place of an error
- [json.encode](json.encode.md) writes the text
