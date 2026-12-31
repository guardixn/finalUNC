# base64decode

Converts standard Base64 text (RFC 4648, section 4) back to the original bytes. It is the reverse of [base64encode](base64encode.md).

**Standard** | [Encoding](../README.md#encoding) | Also named `base64_decode`, `base64.decode`, `crypt.base64decode`, `crypt.base64_decode`, `crypt.base64.decode`, `syn.crypt.base64.decode`

## Syntax

```luau
base64decode(Data: string): string
```

## Example

```luau
local Reply = '{"content":"cHJpbnQoIkhlbGxvIik="}'
local Content = string.match(Reply, '"content":"([^"]+)"')

print(base64decode(Content)) --> print("Hello")
print(#base64decode("AAAA")) --> 3
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | Standard Base64 text with padding, in one line. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Bytes` | `string` | The original bytes with their exact length. |

## Behavior

- The result has no extra zero bytes at the end.
- An empty string gives an empty string.
- Text that is not valid Base64 has no defined result. Some executors raise an error, and others skip the characters that they do not know. The checks accept both, but not wrong or missing bytes. Remove spaces and line breaks first.

## Errors

A missing argument and a table raise an error. For text that is not valid Base64, an error depends on the executor.

## How to build it

1. Return an empty string for an empty text.
2. Decode to a buffer of `Length / 4 * 3` bytes.
3. Subtract the number of `=` signs from the length.
4. Push the result with `lua_pushlstring`.

> [!WARNING]
> A signed `char` as the index of the decode table reads before the table for each byte above 127. Cast to `unsigned char` first.

Usual mistakes:

- `lua_pushstring` gives an empty string for `"AAAA"` in place of 3 zero bytes.
- The `=` signs are decoded as zero bytes, so the result is 1 or 2 bytes too long.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"base64decode"}}
```

**Core checks (5)**

<details>
<summary>matches the examples of RFC 4648 section 10</summary>

**Expected:** the published texts give "f", "fo", "foo", "foob", "fooba" and "foobar" with the exact length

**How to fix:** Turn each 4 characters into 3 bytes, then subtract the number of = signs from the length. Extra zero bytes at the end mean that this step is missing

</details>
<details>
<summary>keeps zero bytes (computed vectors)</summary>

**Expected:** AA== gives one zero byte, AAAA gives three, and YQBi gives a, 0, b

**How to fix:** Push the result with lua\_pushlstring and the decoded length. lua\_pushstring stops at the first zero byte

</details>
<details>
<summary>decodes all 256 byte values (computed vector)</summary>

**Expected:** a text of 344 characters gives the bytes from 0 to 255 in order

**How to fix:** Build the bytes from unsigned values. Do not convert the result to another text encoding such as UTF-8

</details>
<details>
<summary>gives back the data of base64encode</summary>

**Expected:** random bytes of each length from 1 to 64 come back without a change

**How to fix:** Handle the three cases at the end of the text: no =, one =, and two =. Use the same alphabet as base64encode

</details>
<details>
<summary>gives the right result for new random data</summary>

**Expected:** a base64 text that nobody has seen before gives its data

**How to fix:** Decode the text of this call. A table of known results does not have new data

</details>

**Edge cases (5)**

<details>
<summary>reads + and / (RFC 4648 section 4)</summary>

**Expected:** ++// gives the bytes FB EF FF

**How to fix:** Map + to 62 and / to 63 in the decode table. The characters - and \_ belong to the URL alphabet in section 5 of the RFC

</details>
<details>
<summary>gives an empty string for an empty string (RFC 4648 section 10)</summary>

**Expected:** no characters give no bytes, without an error

**How to fix:** Return an empty string when the length is 0. Code that reads the last two characters to count the = signs reads before the start of an empty text

</details>
<details>
<summary>gives no wrong bytes for a character outside of the alphabet (RFC 4648 section 3.3)</summary>

**Expected:** YW\*JjZA== raises an error or gives nil. A decoder that leaves out the star and gives "abcd" is also accepted

**How to fix:** Look up each character, and raise an error for one that is not in the alphabet. Do not read it as 0, and do not stop at it and return the first part, because the script cannot see the damage

</details>
<details>
<summary>decodes one million characters (computed vector)</summary>

**Expected:** 1000000 characters give 750000 correct bytes

**How to fix:** Allocate Length / 4 \* 3 bytes for the output. Do not use a buffer of a fixed size

</details>
<details>
<summary>refuses data that is not text</summary>

**Expected:** nil and a table raise an error

**How to fix:** Read argument 1 with luaL\_checklstring. lua\_tolstring gives a null pointer for these types, and the client can crash

</details>
<!-- checks:end -->

## See also

- [base64encode](base64encode.md) makes the text
