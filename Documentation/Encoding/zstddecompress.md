# zstddecompress

Restores the data of one Zstandard frame (RFC 8878). The frame can come from [zstdcompress](zstdcompress.md), from Roblox or from another program.

**Standard** | [Encoding](../README.md#encoding) | Also named `crypt.zstddecompress`, `crypt.zstd.decompress`

> [!NOTE]
> UNC and sUNC do not describe this function. Volt, Lynx, Madium, Opiumware and Solara document it.

## Syntax

```luau
zstddecompress(Data: string): string
```

## Example

```luau
local Frame = zstdcompress("hello hello hello")

print(zstddecompress(Frame)) --> hello hello hello
print(zstddecompress("\x28\xB5\x2F\xFD\x20\5\x29\0\0hello")) --> hello

local Success, Result = pcall(zstddecompress, "not a frame")

print(Success and Result ~= nil) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | One complete Zstandard frame. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The original data. |

## Behavior

- You give no size, because the frame header contains it.
- Frames from the `zstd` command and from `EncodingService:CompressBuffer` work, with and without a checksum at the end.
- An empty string has no defined result.
- A frame without a content size works in Lynx. Other docs do not say what happens.

## Errors

| When | What happens |
| --- | --- |
| `Data` is missing, or is not a string | An error |
| The data is not a Zstandard frame | An error or nil |
| The frame is damaged or cut | An error or nil |

## How to build it

1. Read the output size with `ZSTD_getFrameContentSize`. The values -1 (`ZSTD_CONTENTSIZE_UNKNOWN`) and -2 (`ZSTD_CONTENTSIZE_ERROR`) are not sizes.
2. Refuse a size above your limit.
3. Call `ZSTD_decompress` and check the result with `ZSTD_isError`.
4. Push the result with `lua_pushlstring`.

> [!WARNING]
> A frame of a few bytes can ask for many gigabytes. Without a limit, one call takes all the memory.

Usual mistakes:

- The error code of `ZSTD_decompress` is used as a length. It is a huge number, and the client closes.
- The result of `ZSTD_decompressStream` is not checked at the end of the input. A cut frame then gives a part of the data and no error.
- The output size is a guess from the input size. A frame of 41 bytes can hold 1 MiB.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"zstddecompress"}}
```

**Core checks (4)**

<details>
<summary>reads a raw block and an RLE block (RFC 8878 section 3.1.1.2)</summary>

**Expected:** two frames made by hand give "hello" and 20 letters a

**How to fix:** Give the whole frame to ZSTD\_decompress. The frame has a magic number, a header and blocks, and there is no size in front of it

</details>
<details>
<summary>reads a compressed block (computed with libzstd, RFC 8878)</summary>

**Expected:** a frame of 182 bytes from libzstd gives the original 409 bytes of text

**How to fix:** Use ZSTD\_decompress of a current library. This block has Huffman literals and FSE sequences, so a decoder that knows only simple blocks fails

</details>
<details>
<summary>gives back the data of zstdcompress</summary>

**Expected:** random bytes, repeated text and all 256 byte values come back without a change

**How to fix:** Read the output size with ZSTD\_getFrameContentSize, and push the result with lua\_pushlstring and the size that ZSTD\_decompress returns

</details>
<details>
<summary>gives the right result for new random data</summary>

**Expected:** a frame of data that nobody has seen before gives this data

**How to fix:** Decompress the frame of this call with ZSTD\_decompress

</details>

**Edge cases (7)**

<details>
<summary>reads a frame with no data (RFC 8878)</summary>

**Expected:** a frame with a content size of 0 gives an empty string

**How to fix:** A content size of 0 is legal and is not an error. The error values of ZSTD\_getFrameContentSize are -1 and -2

</details>
<details>
<summary>reads a frame with a checksum (RFC 8878 section 3.1.1)</summary>

**Expected:** a frame that ends with the correct checksum of 4 bytes gives "hello"

**How to fix:** Give the full frame to ZSTD\_decompress, which reads and compares the checksum itself. The zstd program adds a checksum to each file by default

</details>
<details>
<summary>refuses a frame with a wrong checksum (RFC 8878 section 3.1.1)</summary>

**Expected:** the same frame with one other bit in the checksum raises an error or gives nil

**How to fix:** Check the result with ZSTD\_isError. ZSTD\_decompress finds the wrong checksum itself, but the output buffer already has the data at that moment

</details>
<details>
<summary>decompresses 41 bytes to 1 MiB (RFC 8878, eight RLE blocks)</summary>

**Expected:** eight RLE blocks of 128 KiB give 1048576 letters a

**How to fix:** Take the output size from the frame header, or use the streaming functions. Do not guess it from the input size

</details>
<details>
<summary>reads a frame that Roblox made (EncodingService)</summary>

**Expected:** the output of EncodingService:CompressBuffer gives the original data

**How to fix:** Support all frame header variants of RFC 8878: a content size of 1, 2, 4 or 8 bytes, with or without a window descriptor and a checksum

</details>
<details>
<summary>refuses data that is not a Zstandard frame</summary>

**Expected:** a wrong magic number and plain text raise an error or give nil

**How to fix:** Check each result with ZSTD\_isError and raise an error with luaL\_error. The error code is a huge number, and it is not a length

</details>
<details>
<summary>refuses a frame that ends too early</summary>

**Expected:** a raw block without its last byte raises an error or gives nil, and never a cut text

**How to fix:** Check the result of ZSTD\_decompress with ZSTD\_isError. With ZSTD\_decompressStream, a result that is not 0 at the end of the input means that data is missing

</details>
<!-- checks:end -->

## See also

- [zstdcompress](zstdcompress.md) makes the frame
