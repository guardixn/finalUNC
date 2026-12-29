# lz4decompress

Restores the data of one raw LZ4 block, such as the result of [lz4compress](lz4compress.md).

**Standard** | Encoding | Aliases: `crypt.lz4decompress`, `crypt.lz4.decompress`, `lz4.decompress`, `lz4_decompress`

## Syntax

```luau
lz4decompress(Data: string, Size: number?): string
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | One raw LZ4 block. |
| `Size` | `number?` | The length of the original data in bytes. Always give it, because many executors need it. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The original data. |

## Behavior

The exact length as `Size` works everywhere. Everything else depends on the executor:

| Source | `Size` |
| --- | --- |
| sUNC | Not documented. The function has one parameter |
| Volt | Required. The largest length of the result |
| Athena, Lynx, Potassium, Saiko, Solara, Velocity | Required |
| Real | Optional. Without it, the output has only the size of the input |

- A size that is too large adds no bytes to the result.
- A size that is too small never gives a part of the data in silence. Some executors ignore the size and return everything.
- A damaged block raises an error or gives nil, and never other bytes of memory.
- LZ4 frames, which are the `.lz4` files of other programs, are not accepted.

## Errors

| When | What happens |
| --- | --- |
| `Data` is missing, or is not a string | An error |
| The block is damaged, or it is not a raw block | An error or nil |
| `Size` is missing or too small | An error in executors that need it |

## Example

```luau
local Text = string.rep("Workspace.Part ", 50)
local Block = lz4compress(Text)

print(lz4decompress(Block, #Text) == Text) --> true
print(lz4decompress("\x50hello", 5)) --> hello
print(lz4decompress("\x1Aa\1\0\x50aaaaa", 20)) --> aaaaaaaaaaaaaaaaaaaa
```

## Notes for executor developers

1. Check that `Size` is not negative before you cast it to `size_t`.
2. Call `LZ4_decompress_safe(Input, Output, InputLength, OutputCapacity)`.
3. Raise an error for a negative result. For other results, push exactly that number of bytes.
4. Without a size, start with a buffer of a few times the input length, and double it until the call succeeds. Set an upper limit.

> [!WARNING]
> `LZ4_decompress_fast` trusts the block. A damaged block makes it read outside the buffer, which can close the client or show other memory to the script.

If you write the decoder yourself: a sequence has a token byte, literals, a 2-byte offset with the low byte first, and a match of 4 bytes or more. A length field of 15 continues in the next bytes, until one of them is not 255.

Usual mistakes:

- `memcpy` copies a match that overlaps its own output. An offset of 1 must repeat one byte.
- The buffer is pushed with the given size, so the text ends with zero bytes.
- The output stops at 10 times the input. A block of 4 KiB can hold 1 MiB.
- `LZ4_decompress_safe_partial` gives a part of the data without an error.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| reads a block with only literals (LZ4 block format) | Core | the token 0x50 and 5 letters give "hello" | Use LZ4_decompress_safe on the raw block. LZ4F_decompress wants a frame header, and some wrappers want the size in front |
| copies a match that does not overlap (LZ4 block format) | Core | matches with the offsets 8 and 4 repeat earlier output | Copy M + 4 bytes from the output position minus the offset. The offset has 2 bytes, with the low byte first |
| copies a match that overlaps its own output (LZ4 block format) | Core | matches with the offsets 1, 2 and 3 repeat the last 1, 2 and 3 bytes | Copy byte by byte from low to high addresses when the length is larger than the offset. memcpy and memmove give wrong bytes here |
| reads lengths with extra bytes (LZ4 block format) | Core | runs of 14, 15, 269 and 270 literals and matches of 18, 19 and 274 bytes are complete | When the 4-bit field is 15, add the next bytes until one byte is not 255. A field of 15 always has an extra byte, and this byte can be 0 |
| gives back the data of lz4compress | Core | random bytes, repeated text and all 256 byte values come back without a change | Use the same format in both functions: one raw block, with no frame and no size in front |
| reads the high byte of an offset (LZ4 block format) | Strict | matches with the offsets 256 and 65535 copy the correct bytes | Calculate the offset as Low + High * 256 from unsigned bytes. Keep the last 65535 bytes of the output available |
| keeps zero bytes (LZ4 block format) | Strict | a block with the bytes 0, 1, 0, 2, 0 gives all five bytes | Push the result with lua_pushlstring and the number of written bytes. lua_pushstring gives an empty string here |
| decompresses 4 KiB to 1 MiB (LZ4 block format) | Strict | one match of 1048570 bytes gives 1048576 zero bytes | Allocate the output from the given size, not from the input size times 10. Use size_t for the match length |
| adds nothing when the given size is too large | Strict | a block of 5 bytes with the size 100 gives "hello" or raises an error | Push the number of bytes that LZ4_decompress_safe returns. If you push the whole buffer, the text ends with zero bytes or old memory |
| does not cut the data when the given size is too small | Strict | a block of 20 bytes with the size 10 raises an error, gives nothing, or gives all 20 bytes | Raise an error when LZ4_decompress_safe returns a negative number. Do not use LZ4_decompress_safe_partial, because the script cannot see that data is missing |
| works without a size, or raises an error | Strict | a call with only the block gives all 20 bytes or raises an error | Grow the output buffer until the block fits when argument 2 is nil. sUNC documents only one argument, so never use 0 as the size without an error |
| refuses a block that ends too early (LZ4 block format) | Strict | eight blocks with missing literals, length bytes or offset bytes raise an error or give nil | Check the input position before each read. LZ4_decompress_safe does this and returns a negative number. LZ4_decompress_fast does not |
| refuses an offset before the start of the output (LZ4 block format) | Strict | an offset that is larger than the output so far raises an error or gives nil | Compare the offset with the number of bytes in the output before you copy. Without this check the result has bytes from other memory of the client |
| refuses the largest offset at the start (LZ4 block format) | Strict | an offset of 65535 after one byte raises an error or gives nil | Do not use LZ4_decompress_fast. It trusts the block and reads 64 KiB before the buffer, which can crash the client |
| refuses a frame and a size in front (LZ4 frame format) | Strict | an LZ4 frame and a block with a 4-byte size in front raise an error or give nil | Accept only the raw block. If the function guesses the format, some raw blocks are read in the wrong way |
<!-- checks:end -->

## See also

- [lz4compress](lz4compress.md) makes the block
