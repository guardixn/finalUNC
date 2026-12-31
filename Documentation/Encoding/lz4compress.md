# lz4compress

Compresses a string to one raw LZ4 block. LZ4 is very fast, so it fits data that you save often. [zstdcompress](zstdcompress.md) gives smaller results.

**Standard** | [Encoding](../README.md#encoding) | Also named `crypt.lz4compress`, `crypt.lz4.compress`, `lz4.compress`, `lz4_compress`

## Syntax

```luau
lz4compress(Data: string): string
```

## Example

```luau
local Save = string.rep("position = 0, 5, 0\n", 200)
local Block = lz4compress(Save)

print(#Save) --> 3800
print(#Block < 400) --> true
print(lz4decompress(Block, #Save) == Save) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | The bytes to compress. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Block` | `string` | One raw LZ4 block, with no header, no size and no checksum. |

## Behavior

- The block does not contain the length of the data. Save that number too, because most executors need it to decompress.
- Repeated data gets much smaller. Random data can grow, up to `#Data + #Data // 255 + 16` bytes.
- The exact bytes depend on the library, so do not compare two blocks. Only data of 12 bytes or less has one legal block: one token byte and then the data.
- The result for an empty string depends on the executor.

## Errors

A missing argument and a table raise an error. The effect of a number is not defined.

## How to build it

1. Allocate `LZ4_compressBound(Length)` bytes.
2. Call `LZ4_compress_default`.
3. Push exactly the number of bytes that it returns, with `lua_pushlstring`.

> [!TIP]
> Python, Rust and C# wrappers often put the original size in front of the block. Look for a "raw block" option.

Usual mistakes:

- `LZ4F_compressFrame` makes a frame. The result then starts with the bytes 04 22 4D 18.
- `lua_pushstring` cuts the block, because the offset of a near match has a zero byte.
- The full buffer comes back, with old memory after the block.
- A match ends too near to the end of the data. The last 5 bytes must be literals, and the last match must start 12 or more bytes before the end.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"lz4compress"}}
```

**Core checks (4)**

<details>
<summary>writes a raw block (LZ4 block format, literals only)</summary>

**Expected:** 5 and 12 bytes of text give one token byte and then the text, because short data has only one legal block

**How to fix:** Use LZ4\_compress\_default and return only the block. LZ4F\_compressFrame adds a frame header, and some wrappers add the size in front

</details>
<details>
<summary>gives a block that another decoder can read (LZ4 block format)</summary>

**Expected:** a decoder inside finalUNC gets the original data from repeated text, random bytes, the sUNC sample and all 256 byte values

**How to fix:** Return exactly the number of bytes that the compressor reports, with lua\_pushlstring. Each match needs a 2-byte offset with the low byte first

</details>
<details>
<summary>makes repeated data smaller</summary>

**Expected:** 1600 bytes of repeated text give less than 400 bytes

**How to fix:** Search for matches with a hash table of 4-byte sequences. Return the written size, not the size of the buffer from LZ4\_compressBound

</details>
<details>
<summary>gives the right result for new random data</summary>

**Expected:** another decoder gets data that nobody has seen before from the result

**How to fix:** Write a raw LZ4 block of the bytes of this call, without a frame and without the size in front

</details>

**Edge cases (5)**

<details>
<summary>keeps zero bytes</summary>

**Expected:** 100 zero bytes and the text a, 0, b are complete in the block

**How to fix:** Read the data with luaL\_checklstring and push the block with lua\_pushlstring. A short offset has a zero byte, so lua\_pushstring cuts the block

</details>
<details>
<summary>stays in the size limit for data without repeats (LZ4_compressBound)</summary>

**Expected:** the 256 different byte values give at most 273 bytes

**How to fix:** Return the number that LZ4\_compress\_default gives, not the size of the buffer. The limit is Length + Length / 255 + 16

</details>
<details>
<summary>follows the end rules of the LZ4 block format</summary>

**Expected:** the last 5 bytes are literals, and the last match starts 12 or more bytes before the end of the data

**How to fix:** Stop the search for matches 12 bytes before the end, and end each match 5 bytes before the end. The fast decoders of liblz4 refuse other blocks

</details>
<details>
<summary>compresses 256 KiB (LZ4 block format)</summary>

**Expected:** 262144 bytes of repeated text come back complete from the block

**How to fix:** Use size\_t for positions and lengths, and limit the offset to 65535. Positions in 16 bits overflow after 64 KiB

</details>
<details>
<summary>refuses data that is not text</summary>

**Expected:** nil and a table raise an error

**How to fix:** Read argument 1 with luaL\_checklstring. lua\_tolstring gives a null pointer for these types, and the client can crash

</details>
<!-- checks:end -->

## See also

- [lz4decompress](lz4decompress.md) restores the data
- [zstdcompress](zstdcompress.md) compresses better
