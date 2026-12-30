# json.encode

Converts a Luau value to JSON text. Use it to save settings or to build the body of a web request. Unlike `HttpService:JSONEncode`, it can tell an empty list from an empty object.

**Optional** | [Encoding](../README.md#encoding) | Also named `json.stringify`

> [!NOTE]
> Real documents this library, and Kawaii has the same names. All other executors leave it out, and `HttpService` does most of the work there.

## Syntax

```luau
json.encode(Value: any, Options: any?): string
```

## Example

```luau
local Settings = {
    enabled = true,
    friends = json.array()
}

local Text = json.encode(Settings)
local Data = json.decode(Text)

print(string.find(Text, '"friends":[]', 1, true) ~= nil) --> true
print(Data.enabled) --> true
print(json.encode({1, 2, 3})) --> [1,2,3]
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Value` | `any` | nil, a boolean, a number, a string or a table. |
| `Options` | `any?` | Real accepts a table with fields such as `pretty`, `sortKeys` and `maxDepth`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The JSON text. |

## Behavior

- A table with the items 1 to `#Table` becomes a list. Other tables become an object.
- `json.array()` makes a table that stays a list when it is empty, and `json.object()` makes one that stays an object.
- The order of the keys in an object is not defined.
- `json.encodePretty`, or `json.pretty`, writes the same data on several lines.
- `json.quote(Text)` writes one text with quotation marks, and `json.escape(Text)` writes it without them.

## Errors

| When | What happens |
| --- | --- |
| A table contains itself | An error |
| The table is deeper than the limit | An error. Real allows up to 4096 levels |
| A value has a type that JSON does not have, such as a function | `null` in Real. Other docs do not define it |

## How to build it

1. Select the output by the type of the value.
2. For a table, look at the mark of `json.array` and `json.object` first, then at `#Table`.
3. Escape `"`, `\` and each byte below 0x20 in texts. Copy UTF-8 bytes as they are.
4. Write numbers in the shortest form that gives the same double (`std::to_chars`).

> [!WARNING]
> Count the depth. A table that contains itself makes an encoder without a limit call itself until the stack is full, and the client closes.

Usual mistakes:

- `%.14g` or `%f` writes numbers, so 9007199254740991 and 1/3 change.
- `strlen` measures the text, which then ends at the first zero byte.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"json.encode"}}
```

**Core checks (3)**

<details>
<summary>writes single values and lists (RFC 8259)</summary>

**Expected:** 1, "a", true and nil give 1, "a", true and null, and {1, 2, 3} gives \[1,2,3\]. Spaces and the form 1.0 are allowed

**How to fix:** Select the output by the type of the value. A table with the keys 1 to #Table is an array, and nil at the top is the word null

</details>
<details>
<summary>writes nested tables that Roblox can read</summary>

**Expected:** HttpService:JSONDecode gives the same nested data back

**How to fix:** Write each key as a text in quotation marks, then a colon and the value. Put commas only between the items

</details>
<details>
<summary>escapes special characters (RFC 8259 section 7)</summary>

**Expected:** a quotation mark, a backslash, a line break, a zero byte and UTF-8 letters come back without a change

**How to fix:** Write \" and \\ for the two special characters, and \u00XX for each byte below 0x20. Copy UTF-8 bytes as they are

</details>

**Edge cases (5)**

<details>
<summary>keeps numbers exact</summary>

**Expected:** 0.1, 1/3, -1.5e300 and 9007199254740991 come back with the same value

**How to fix:** Write the shortest text that gives the same double, or use %.17g. The formats %f and %.14g lose digits

</details>
<details>
<summary>keeps empty lists and empty objects apart</summary>

**Expected:** json.array() gives \[\] and json.object() gives {}

**How to fix:** Mark the tables of json.array and json.object, and read the mark in json.encode. An empty Luau table alone does not show its kind

</details>
<details>
<summary>json.encodePretty writes the same data on several lines</summary>

**Expected:** the text has line breaks, and HttpService:JSONDecode gives the same data back

**How to fix:** Use one encoder for both functions, and add only spaces and line breaks between the parts

</details>
<details>
<summary>json.escape and json.quote write one text</summary>

**Expected:** a line break gives \n, and a"b gives "a\"b" with json.quote

**How to fix:** Use the text part of the encoder. json.escape returns it without the outer quotation marks, and json.quote with them

</details>
<details>
<summary>refuses a table that contains itself</summary>

**Expected:** the call raises an error, and the game continues

**How to fix:** Count the depth and raise an error at a limit, such as the 4096 levels of Real. Without a limit, the encoder calls itself until the stack is full, and the client closes

</details>
<!-- checks:end -->

## See also

- [json.decode](json.decode.md) reads the text again
- [json.validate](json.validate.md) checks a text
