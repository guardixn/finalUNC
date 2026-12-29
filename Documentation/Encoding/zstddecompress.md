# zstddecompress

Restores the data of one Zstandard frame (RFC 8878). The frame can come from [zstdcompress](zstdcompress.md), from Roblox or from another program.

**Extended** | Encoding | Aliases: `crypt.zstddecompress`, `crypt.zstd.decompress`

> [!NOTE]
> UNC and sUNC do not describe this function. Volt, Lynx, Madium, Opiumware and Solara document it.

## Syntax

```luau
zstddecompress(Data: string): string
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

## Example

```luau
local Frame = zstdcompress("hello hello hello")

print(zstddecompress(Frame)) --> hello hello hello
print(zstddecompress("\x28\xB5\x2F\xFD\x20\5\x29\0\0hello")) --> hello

local Success, Result = pcall(zstddecompress, "not a frame")

print(Success and Result ~= nil) --> false
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| reads a raw block and an RLE block (RFC 8878 section 3.1.1.2) | Core | two frames made by hand give "hello" and 20 letters a | Give the whole frame to ZSTD_decompress. The frame has a magic number, a header and blocks, and there is no size in front of it |
| reads a compressed block (computed with libzstd, RFC 8878) | Core | a frame of 182 bytes from libzstd gives the original 409 bytes of text | Use ZSTD_decompress of a current library. This block has Huffman literals and FSE sequences, so a decoder that knows only simple blocks fails |
| gives back the data of zstdcompress | Core | random bytes, repeated text and all 256 byte values come back without a change | Read the output size with ZSTD_getFrameContentSize, and push the result with lua_pushlstring and the size that ZSTD_decompress returns |
| reads a frame with no data (RFC 8878) | Strict | a frame with a content size of 0 gives an empty string | A content size of 0 is legal and is not an error. The error values of ZSTD_getFrameContentSize are -1 and -2 |
| reads a frame with a checksum (RFC 8878 section 3.1.1) | Strict | a frame that ends with the correct checksum of 4 bytes gives "hello" | Give the full frame to ZSTD_decompress, which reads and compares the checksum itself. The zstd program adds a checksum to each file by default |
| decompresses 41 bytes to 1 MiB (RFC 8878, eight RLE blocks) | Strict | eight RLE blocks of 128 KiB give 1048576 letters a | Take the output size from the frame header, or use the streaming functions. Do not guess it from the input size |
| reads a frame that Roblox made (EncodingService) | Strict | the output of EncodingService:CompressBuffer gives the original data | Support all frame header variants of RFC 8878: a content size of 1, 2, 4 or 8 bytes, with or without a window descriptor and a checksum |
| refuses data that is not a Zstandard frame | Strict | a wrong magic number and plain text raise an error or give nil | Check each result with ZSTD_isError and raise an error with luaL_error. The error code is a huge number, and it is not a length |
| refuses a frame that ends too early | Strict | a raw block without its last byte raises an error or gives nil, and never a cut text | Check the result of ZSTD_decompress with ZSTD_isError. With ZSTD_decompressStream, a result that is not 0 at the end of the input means that data is missing |
<!-- checks:end -->

## See also

- [zstdcompress](zstdcompress.md) makes the frame
