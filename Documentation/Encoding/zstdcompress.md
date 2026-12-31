# zstdcompress

Compresses a string to one Zstandard frame (RFC 8878). Use it for data that must be small, such as a saved map or a large log.

**Standard** | [Encoding](../README.md#encoding) | Also named `crypt.zstdcompress`, `crypt.zstd.compress`

> [!NOTE]
> UNC and sUNC do not describe this function. Volt, Lynx, Madium, Opiumware and Solara document it.

## Syntax

```luau
zstdcompress(Data: string, Level: number?): string
```

## Example

```luau
local Log = string.rep("[12:00:01] Player joined\n", 100)
local Frame = zstdcompress(Log, 19)

print(#Frame < #Log / 4) --> true
print(zstddecompress(Frame) == Log) --> true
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

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"zstdcompress"}}
```

**Core checks (4)**

<details>
<summary>writes a frame with the magic number of RFC 8878</summary>

**Expected:** the result starts with the bytes 28 B5 2F FD

**How to fix:** Return the output of ZSTD\_compress without a change. Do not add a size in front, and do not use the magicless format

</details>
<details>
<summary>gives a frame that zstddecompress can read</summary>

**Expected:** random bytes, repeated text and all 256 byte values come back without a change

**How to fix:** Read the data with luaL\_checklstring and push the frame with lua\_pushlstring. Frames often have zero bytes, so lua\_pushstring cuts them

</details>
<details>
<summary>makes repeated data smaller</summary>

**Expected:** 1300 bytes of repeated text give less than 325 bytes

**How to fix:** Return the size that ZSTD\_compress gives, not the size of the buffer from ZSTD\_compressBound

</details>
<details>
<summary>gives the right result for new random data</summary>

**Expected:** Roblox can decompress the result, and gets data that nobody has seen before

**How to fix:** Write a real Zstandard frame of the bytes of this call

</details>

**Edge cases (4)**

<details>
<summary>gives a frame that Roblox can read (EncodingService)</summary>

**Expected:** EncodingService:DecompressBuffer gives the original data

**How to fix:** Use one normal frame of RFC 8878. A frame of a custom dictionary or of an old library version is not readable for other programs

</details>
<details>
<summary>accepts the levels -7, 1 and 22</summary>

**Expected:** each level gives a frame that zstddecompress can read

**How to fix:** Read argument 2 as a signed integer and pass it to ZSTD\_compress. The range is -7 to 22, and negative levels are the fast ones

</details>
<details>
<summary>compresses an empty string</summary>

**Expected:** the empty string gives a frame, and zstddecompress gives the empty string back

**How to fix:** Do not return early when the length is 0. ZSTD\_compress writes a legal frame for it

</details>
<details>
<summary>refuses data that is not text</summary>

**Expected:** nil and a table raise an error

**How to fix:** Read argument 1 with luaL\_checklstring. lua\_tolstring gives a null pointer for these types, and the client can crash

</details>
<!-- checks:end -->

## See also

- [zstddecompress](zstddecompress.md) restores the data
- [lz4compress](lz4compress.md) is faster
