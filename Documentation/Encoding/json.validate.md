# json.validate

Tells if a text is exactly one complete JSON value. Use it before you save or send a text that a person wrote.

**Optional** | [Encoding](../README.md#encoding)

## Syntax

```luau
json.validate(Text: string, Options: any?): (boolean, string?, number?)
```

## Example

```luau
print((json.validate('{"value":42}'))) --> true
print((json.validate('{"value":42,}'))) --> false
print((json.validate(""))) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The text to check. |
| `Options` | `any?` | The options of [json.decode](json.decode.md). |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsValid` | `boolean` | true if the text is one JSON value. |
| `Message` | `string?` | The reason, only for bad text. |
| `Position` | `number?` | The byte where the parser stopped, only for bad text. |

## Behavior

- A single number, text, boolean or `null` is valid JSON.
- An empty text is not valid.
- Real and Kawaii have the function. Only Real documents the message and the position.

## Errors

Bad JSON raises no error. In Real, an argument that is not a string does.

## How to build it

Run the parser of `json.decode` over the full text and catch its error. Two results are easy to get wrong:

- Characters after the first value make the text invalid. A parser that stops there reports `[1] [2]` as valid.
- An empty text gives false, not an error.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"json.validate"}}
```

**Core checks (2)**

<details>
<summary>returns true for JSON text (RFC 8259)</summary>

**Expected:** an object, a list, a number, null and a text with escapes give true

**How to fix:** Run the parser of json.decode over the full text, and return true when it reports no error

</details>
<details>
<summary>returns false for other text (RFC 8259)</summary>

**Expected:** cut text, extra text, a comma before } and an empty text give false, and raise no error

**How to fix:** Catch the error of the parser and return false. Also return false when characters remain after the first value

</details>

**Edge cases (1)**

<details>
<summary>tells the reason</summary>

**Expected:** bad text gives a message as the second result

**How to fix:** Return the message of the parser after false, and its position after the message

</details>
<!-- checks:end -->

## See also

- [json.decodeSafe](json.decodeSafe.md) also returns the value
