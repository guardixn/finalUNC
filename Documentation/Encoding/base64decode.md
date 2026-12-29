# base64decode

Converts standard Base64 text (RFC 4648, section 4) back to the original bytes. It is the reverse of [base64encode](base64encode.md).

**Standard** | Encoding | Aliases: `base64_decode`, `base64.decode`, `crypt.base64decode`, `crypt.base64_decode`, `crypt.base64.decode`, `syn.crypt.base64.decode`

## Syntax

```luau
base64decode(Data: string): string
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

## Example

```luau
local Reply = '{"content":"cHJpbnQoIkhlbGxvIik="}'
local Content = string.match(Reply, '"content":"([^"]+)"')

print(base64decode(Content)) --> print("Hello")
print(#base64decode("AAAA")) --> 3
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| matches the examples of RFC 4648 section 10 | Core | the published texts give "f", "fo", "foo", "foob", "fooba" and "foobar" with the exact length | Turn each 4 characters into 3 bytes, then subtract the number of = signs from the length. Extra zero bytes at the end mean that this step is missing |
| keeps zero bytes (computed vectors) | Core | AA== gives one zero byte, AAAA gives three, and YQBi gives a, 0, b | Push the result with lua_pushlstring and the decoded length. lua_pushstring stops at the first zero byte |
| decodes all 256 byte values (computed vector) | Core | a text of 344 characters gives the bytes from 0 to 255 in order | Build the bytes from unsigned values. Do not convert the result to another text encoding such as UTF-8 |
| gives back the data of base64encode | Core | random bytes of each length from 1 to 64 come back without a change | Handle the three cases at the end of the text: no =, one =, and two =. Use the same alphabet as base64encode |
| reads + and / (RFC 4648 section 4) | Strict | ++// gives the bytes FB EF FF | Map + to 62 and / to 63 in the decode table. The characters - and _ belong to the URL alphabet in section 5 of the RFC |
| gives an empty string for an empty string (RFC 4648 section 10) | Strict | no characters give no bytes, without an error | Return an empty string when the length is 0. Code that reads the last two characters to count the = signs reads before the start of an empty text |
| gives no wrong bytes for a character outside of the alphabet (RFC 4648 section 3.3) | Strict | YW*JjZA== raises an error or gives nil. A decoder that leaves out the star and gives "abcd" is also accepted | Look up each character, and raise an error for one that is not in the alphabet. Do not read it as 0, and do not stop at it and return the first part, because the script cannot see the damage |
| decodes one million characters (computed vector) | Strict | 1000000 characters give 750000 correct bytes | Allocate Length / 4 * 3 bytes for the output. Do not use a buffer of a fixed size |
| refuses data that is not text | Strict | nil and a table raise an error | Read argument 1 with luaL_checklstring. lua_tolstring gives a null pointer for these types, and the client can crash |
<!-- checks:end -->

## See also

- [base64encode](base64encode.md) makes the text
