# zstdcompress

Compresses a string to one Zstandard frame (RFC 8878). Use it for data that must be small, such as a saved map or a large log.

**Extended** | Encoding | Aliases: `crypt.zstdcompress`, `crypt.zstd.compress`

> [!NOTE]
> UNC and sUNC do not describe this function. Volt, Lynx, Madium, Opiumware and Solara document it.

## Syntax

```luau
zstdcompress(Data: string, Level: number?): string
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | The bytes to compress. |
| `Level` | `number?` | From -7 (fast) to 22 (small). Without it, the library uses its default. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Frame` | `string` | One Zstandard frame. It starts with the bytes 28 B5 2F FD. |

## Behavior

- The frame normally contains the length of the data, so [zstddecompress](zstddecompress.md) needs no size.
- Other programs can read the frame, for example the `zstd` command and `EncodingService:DecompressBuffer` in Roblox.
- The exact bytes depend on the version of the library, so do not compare two frames.
- An empty string gives a short frame, not an empty string.
- A level outside -7 to 22 has no defined effect.

## Errors

A missing argument and a table raise an error. The effect of a number is not defined.

## Example

```luau
local Log = string.rep("[12:00:01] Player joined\n", 100)
local Frame = zstdcompress(Log, 19)

print(#Frame < #Log / 4) --> true
print(zstddecompress(Frame) == Log) --> true
```

## Notes for executor developers

1. Allocate `ZSTD_compressBound(Length)` bytes.
2. Call `ZSTD_compress` with the level as a signed number.
3. Check the result with `ZSTD_isError`, then push exactly that number of bytes.

> [!TIP]
> With `ZSTD_compressStream2`, call `ZSTD_CCtx_setPledgedSrcSize` first. Without it the frame has no content size, and `EncodingService` cannot read it.

Usual mistakes:

- `lua_pushstring` ends the frame at its first zero byte.
- The full buffer comes back, and the data does not get smaller.
- The original size stands in front of the frame.
- The level is unsigned, so -7 becomes a huge number.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| writes a frame with the magic number of RFC 8878 | Core | the result starts with the bytes 28 B5 2F FD | Return the output of ZSTD_compress without a change. Do not add a size in front, and do not use the magicless format |
| gives a frame that zstddecompress can read | Core | random bytes, repeated text and all 256 byte values come back without a change | Read the data with luaL_checklstring and push the frame with lua_pushlstring. Frames often have zero bytes, so lua_pushstring cuts them |
| makes repeated data smaller | Core | 1300 bytes of repeated text give less than 325 bytes | Return the size that ZSTD_compress gives, not the size of the buffer from ZSTD_compressBound |
| gives a frame that Roblox can read (EncodingService) | Strict | EncodingService:DecompressBuffer gives the original data | Use one normal frame of RFC 8878. A frame of a custom dictionary or of an old library version is not readable for other programs |
| accepts the levels -7, 1 and 22 | Strict | each level gives a frame that zstddecompress can read | Read argument 2 as a signed integer and pass it to ZSTD_compress. The range is -7 to 22, and negative levels are the fast ones |
| compresses an empty string | Strict | the empty string gives a frame, and zstddecompress gives the empty string back | Do not return early when the length is 0. ZSTD_compress writes a legal frame for it |
| refuses data that is not text | Strict | nil and a table raise an error | Read argument 1 with luaL_checklstring. lua_tolstring gives a null pointer for these types, and the client can crash |
<!-- checks:end -->

## See also

- [zstddecompress](zstddecompress.md) restores the data
- [lz4compress](lz4compress.md) is faster
