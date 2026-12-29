# json.validate

Tells if a text is exactly one complete JSON value. Use it before you save or send a text that a person wrote.

**Extended** | Encoding

## Syntax

```luau
json.validate(Text: string, Options: any?): (boolean, string?, number?)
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

## Example

```luau
print((json.validate('{"value":42}'))) --> true
print((json.validate('{"value":42,}'))) --> false
print((json.validate(""))) --> false
```

## Notes for executor developers

Run the parser of `json.decode` over the full text and catch its error. Two results are easy to get wrong:

- Characters after the first value make the text invalid. A parser that stops there reports `[1] [2]` as valid.
- An empty text gives false, not an error.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns true for JSON text (RFC 8259) | Core | an object, a list, a number, null and a text with escapes give true | Run the parser of json.decode over the full text, and return true when it reports no error |
| returns false for other text (RFC 8259) | Core | cut text, extra text, a comma before } and an empty text give false, and raise no error | Catch the error of the parser and return false. Also return false when characters remain after the first value |
| tells the reason | Strict | bad text gives a message as the second result | Return the message of the parser after false, and its position after the message |
<!-- checks:end -->

## See also

- [json.decodeSafe](json.decodeSafe.md) also returns the value
