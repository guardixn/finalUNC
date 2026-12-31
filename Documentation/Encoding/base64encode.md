# base64encode

Converts a string of any bytes to standard Base64 text (RFC 4648, section 4). Use it to put binary data into JSON, a text file or a web request.

**Standard** | [Encoding](../README.md#encoding) | Also named `base64_encode`, `base64.encode`, `crypt.base64encode`, `crypt.base64_encode`, `crypt.base64.encode`, `syn.crypt.base64.encode`, `encodebase64`

## Syntax

```luau
base64encode(Data: string): string
```

## Example

```luau
local Image = "\137PNG\r\n\26\n"
local Text = base64encode(Image)

print(Text) --> iVBORw0KGgo=
print(base64decode(Text) == Image) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | The bytes to encode. Each length is legal, also 0. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The Base64 text with `math.ceil(#Data / 3) * 4` characters. |

## Behavior

- The alphabet is `A-Z`, `a-z`, `0-9`, `+` and `/`. The sign `=` fills the last group.
- The text has one line and no spaces.
- Zero bytes and bytes above 127 are normal data.
- An empty string gives an empty string.

> [!NOTE]
> Base64 is not encryption. In a URL, you must also encode `+`, `/` and `=`.

## Errors

A missing argument and a table raise an error. The effect of a number is not defined.

## How to build it

Read the data with `luaL_checklstring`, encode exactly that number of bytes, and push the text with its length.

Usual mistakes:

- The encoder adds a line break after 64, 72 or 76 characters. Use `Base64Encoder(sink, false)` in Crypto++, `BIO_FLAGS_BASE64_NO_NL` in OpenSSL, or `CRYPT_STRING_NOCRLF` with `CryptBinaryToStringA`.
- `strlen` gives the length, so the data ends at the first zero byte.
- The zero byte at the end of the C string is encoded too.
- The text uses `-` and `_` from the URL alphabet.
- A signed `char` is shifted, and each byte above 127 gives wrong characters.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"base64encode"}}
```

**Core checks (6)**

<details>
<summary>matches the examples of RFC 4648 section 10</summary>

**Expected:** "f", "fo", "foo", "foob", "fooba" and "foobar" give the published text with the = signs

**How to fix:** Write 4 characters for each 3 bytes, and fill the last group with = signs. The zero byte at the end of a C string is not data

</details>
<details>
<summary>encodes the bytes after a zero byte (sUNC example)</summary>

**Expected:** "DummyString", a zero byte and a byte 2 give RHVtbXlTdHJpbmcAAg==

**How to fix:** Read the data with luaL\_checklstring and use its length. The text RHVtbXlTdHJpbmc= means that strlen stopped at the zero byte

</details>
<details>
<summary>encodes all 256 byte values (computed vector)</summary>

**Expected:** the bytes from 0 to 255 give the correct 344 characters

**How to fix:** Shift the bytes as unsigned char. A signed char fills the high bits with 1 for each byte above 127

</details>
<details>
<summary>encodes random bytes that another decoder can read</summary>

**Expected:** a decoder inside finalUNC gets the same bytes back, for each length from 1 to 64

**How to fix:** Calculate the text from the data of this call. Handle the three cases at the end: no =, one = and two =

</details>
<details>
<summary>adds no line breaks (RFC 4648 section 3.1)</summary>

**Expected:** 100 bytes give one line of 136 characters

**How to fix:** Turn line breaks off: Base64Encoder(sink, false) in Crypto++, BIO\_FLAGS\_BASE64\_NO\_NL in OpenSSL, CRYPT\_STRING\_NOCRLF in CryptBinaryToStringA

</details>
<details>
<summary>gives the right result for new random data</summary>

**Expected:** the base64 text of data that nobody has seen before is right

**How to fix:** Encode the bytes of this call. A table of known results does not have new data

</details>

**Edge cases (4)**

<details>
<summary>uses the standard alphabet with + and / (RFC 4648 section 4)</summary>

**Expected:** the bytes FB EF FF give ++//

**How to fix:** Use + for 62 and / for 63. The characters - and \_ belong to the URL alphabet in section 5 of the RFC

</details>
<details>
<summary>gives an empty string for an empty string (RFC 4648 section 10)</summary>

**Expected:** no bytes give no characters, without an error

**How to fix:** Return an empty string when the length is 0. Do not treat an empty string as a missing argument

</details>
<details>
<summary>encodes one million bytes (computed vector)</summary>

**Expected:** 1000002 bytes give 1333336 correct characters

**How to fix:** Allocate (Length + 2) / 3 \* 4 bytes for the output. Do not use a buffer of a fixed size

</details>
<details>
<summary>refuses data that is not text</summary>

**Expected:** nil and a table raise an error

**How to fix:** Read argument 1 with luaL\_checklstring. lua\_tolstring gives a null pointer for these types, and the client can crash

</details>
<!-- checks:end -->

## See also

- [base64decode](base64decode.md) is the reverse
- [crypt.generatebytes](../Crypt/crypt.generatebytes.md) returns random bytes in this format
