# json.decodeSafe

Converts JSON text like [json.decode](json.decode.md), but returns false for bad text in place of an error. Use it for data that you do not control, such as a file that the user can edit.

**Optional** | [Encoding](../README.md#encoding) | Also named `json.tryDecode`

## Syntax

```luau
json.decodeSafe(Text: string, Options: any?): (boolean, any, string?, number?)
```

## Example

```luau
local function Load(Text)
    local Success, Value, Message = json.decodeSafe(Text)

    if not Success then
        return {}, Message
    end

    return Value
end

local Settings, Problem = Load('{"speed":')

print(Problem ~= nil, Settings.speed) --> true nil
print(Load('{"speed":16}').speed) --> 16
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The JSON text. |
| `Options` | `any?` | The options of `json.decode`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Success` | `boolean` | true if the text is valid JSON. |
| `Value` | `any` | The value, or nil for bad text. |
| `Message` | `string?` | The reason, only for bad text. |
| `Position` | `number?` | The byte where the parser stopped, only for bad text. |

## Behavior

- The JSON text `false` gives `true, false`. Test the first result, not the second one.
- Real and Kawaii have the function. Only Real documents the four results.

## Errors

Bad JSON raises no error. In Real, an argument that is not a string still does.

## How to build it

1. Check the type of the argument first.
2. Run the parser and catch its error inside the C function.
3. Push `true` and the value, or `false`, nil, the message and the position.

The usual mistake is to take the first result from the value. The text `false` then looks like an error.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"json.decodeSafe"}}
```

**Core checks (2)**

<details>
<summary>returns true and the value</summary>

**Expected:** \[5\] gives true and a list with 5

**How to fix:** Push true first and the value after it, and return both from the C function

</details>
<details>
<summary>returns false for bad text</summary>

**Expected:** { and \[1\] x give false and nil, and raise no error

**How to fix:** Catch the error of the parser inside the C function. Push false, nil, the message and the position

</details>

**Edge cases (2)**

<details>
<summary>keeps the value false apart from an error</summary>

**Expected:** the text false gives true and false

**How to fix:** Set the first result from the state of the parser, not from the value that it read

</details>
<details>
<summary>tells the reason and the position</summary>

**Expected:** bad text gives a message as the third result and a byte position as the fourth result

**How to fix:** Pass the message of the parser on as a text, and its position as a number. The user needs both to find the mistake

</details>
<!-- checks:end -->

## See also

- [json.validate](json.validate.md) checks the text and builds no value
