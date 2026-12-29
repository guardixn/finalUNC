# lz4compress

Compresses a string to one raw LZ4 block. LZ4 is very fast, so it fits data that you save often. [zstdcompress](zstdcompress.md) gives smaller results.

**Standard** | Encoding | Aliases: `crypt.lz4compress`, `crypt.lz4.compress`, `lz4.compress`, `lz4_compress`

## Syntax

```luau
lz4compress(Data: string): string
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

## Example

```luau
local Save = string.rep("position = 0, 5, 0\n", 200)
local Block = lz4compress(Save)

print(#Save) --> 3800
print(#Block < 400) --> true
print(lz4decompress(Block, #Save) == Save) --> true
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| writes a raw block (LZ4 block format, literals only) | Core | 5 and 12 bytes of text give one token byte and then the text, because short data has only one legal block | Use LZ4_compress_default and return only the block. LZ4F_compressFrame adds a frame header, and some wrappers add the size in front |
| gives a block that another decoder can read (LZ4 block format) | Core | a decoder inside finalUNC gets the original data from repeated text, random bytes, the sUNC sample and all 256 byte values | Return exactly the number of bytes that the compressor reports, with lua_pushlstring. Each match needs a 2-byte offset with the low byte first |
| makes repeated data smaller | Core | 1600 bytes of repeated text give less than 400 bytes | Search for matches with a hash table of 4-byte sequences. Return the written size, not the size of the buffer from LZ4_compressBound |
| keeps zero bytes | Strict | 100 zero bytes and the text a, 0, b are complete in the block | Read the data with luaL_checklstring and push the block with lua_pushlstring. A short offset has a zero byte, so lua_pushstring cuts the block |
| stays in the size limit for data without repeats (LZ4_compressBound) | Strict | the 256 different byte values give at most 273 bytes | Return the number that LZ4_compress_default gives, not the size of the buffer. The limit is Length + Length / 255 + 16 |
| follows the end rules of the LZ4 block format | Strict | the last 5 bytes are literals, and the last match starts 12 or more bytes before the end of the data | Stop the search for matches 12 bytes before the end, and end each match 5 bytes before the end. The fast decoders of liblz4 refuse other blocks |
| compresses 256 KiB (LZ4 block format) | Strict | 262144 bytes of repeated text come back complete from the block | Use size_t for positions and lengths, and limit the offset to 65535. Positions in 16 bits overflow after 64 KiB |
| refuses data that is not text | Strict | nil and a table raise an error | Read argument 1 with luaL_checklstring. lua_tolstring gives a null pointer for these types, and the client can crash |
<!-- checks:end -->

## See also

- [lz4decompress](lz4decompress.md) restores the data
- [zstdcompress](zstdcompress.md) compresses better
