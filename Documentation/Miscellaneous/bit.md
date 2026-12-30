# bit

A table of functions for 32-bit integers. Scripts from LuaJIT and Synapse X call `bit.bxor` and `bit.band`. In new scripts, use `bit32`, which is a part of Luau.

**Optional** | [Miscellaneous](../README.md#miscellaneous)

> [!NOTE]
> Volt has this library behind the setting "Bit Library", which is off by default. If finalUNC reports it as missing there, turn the setting on.

## Syntax

```luau
bit.band(...: number): number
bit.bor(...: number): number
bit.bxor(...: number): number
bit.bnot(Value: number): number
```

## Example

```luau
local function Mix(Text, Key)
    return (string.gsub(Text, ".", function(Byte)
        return string.char(bit.bxor(string.byte(Byte), Key))
    end))
end

print(bit.band(0xF0, 0xCC)) --> 192
print(bit.bnot(0) % 2 ^ 32) --> 4294967295
print(Mix(Mix("secret", 42), 42)) --> secret
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `...` | `number` | Two or more 32-bit numbers. |
| `Value` | `number` | One 32-bit number. |
| `Count` | `number` | The number of bits for the shift functions below. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Result` | `number` | The 32-bit result. Volt gives an unsigned number. Synapse X, Volcano and Velocity give a signed one. |

## Behavior

These functions exist in most of the libraries, but no list is the same everywhere. Volcano has only the last five rows, because `bit32` does the rest:

| Function | Effect |
| --- | --- |
| `lshift(Value, Count)`, `rshift(Value, Count)` | Move the bits and fill with zero |
| `arshift(Value, Count)` | Moves the bits to the right and repeats the highest bit |
| `rol(Value, Count)`, `ror(Value, Count)` | Move the bits in a circle |
| `bswap(Value)` | Turns the order of the 4 bytes around |
| `badd`, `bsub`, `bmul`, `bdiv` | Calculate in 32 bits |
| `tobit(Value)` | Converts a number to 32 bits |
| `tohex(Value)` | Gives hexadecimal text: `ff` in Volt, `000000ff` in Volcano and Velocity |

`bit.bnot(0)` can be `-1` or `4294967295`. Both mean the same 32 bits. Use `Result % 2 ^ 32` before you compare or print a result.

## Errors

The docs define no errors. Volt skips arguments that are not numbers.

## How to build it

1. Convert each argument to `uint32_t`. For a negative number, cast through `int64_t` first.
2. Loop over all arguments for `band`, `bor`, `bxor`, `badd`, `bsub` and `bmul`.
3. Use `int32_t` only for `arshift`.

> [!WARNING]
> `bdiv(1, 0)` is an integer division by zero. It is a processor exception and closes the client, so check the divisor first.

A `double` cannot hold the product of two large 32-bit numbers. Calculate `bmul` with integers.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"bit"}}
```

**Core checks (2)**

<details>
<summary>is a table of functions</summary>

**Expected:** bit is a table with some of the known functions, such as band, bxor or badd. No list is the same in all executors

**How to fix:** Add a table with the name bit to the global environment. The functions of bit32 can do the work of band, bor, bxor and bnot

</details>
<details>
<summary>combines bits</summary>

**Expected:** band, bor, bxor and bnot give the correct 32 bits. A signed result is also correct, so -1 counts as 4294967295

**How to fix:** Convert each argument to uint32\_t, calculate, and push the result as a number. Convert a negative double through int64\_t first

</details>

**Edge cases (6)**

<details>
<summary>shifts bits</summary>

**Expected:** lshift and rshift fill with zero bits, and arshift repeats the highest bit

**How to fix:** Use uint32\_t for lshift and rshift, and int32\_t for arshift. Use only the low 5 bits of the count

</details>
<details>
<summary>rotates bits and swaps bytes</summary>

**Expected:** bits that leave rol or ror on one side come back on the other side, and bswap turns 12345678 into 78563412

**How to fix:** Use std::rotl, std::rotr and \_byteswap\_ulong on a uint32\_t

</details>
<details>
<summary>calculates in 32 bits</summary>

**Expected:** badd, bsub and bmul continue at 0 after 4294967295, also for a product above 2^53, and bdiv(7, 2) gives 3

**How to fix:** Calculate with uint32\_t and not with double. A double cannot hold the product of two large 32-bit numbers

</details>
<details>
<summary>accepts more than two values</summary>

**Expected:** band, bor, bxor and badd use all three arguments

**How to fix:** Loop from 1 to lua\_gettop(L) and combine each argument with the result so far

</details>
<details>
<summary>tohex and tobit convert a number</summary>

**Expected:** tohex(255) gives ff or 000000ff, and tobit(0xFFFFFFFF) gives -1 or 4294967295

**How to fix:** Print the uint32\_t with %x or %08x. The result is a text for tohex and a number for tobit

</details>
<details>
<summary>survives a division by zero</summary>

**Expected:** bdiv(1, 0) raises an error or gives a number, and the game continues

**How to fix:** Check the divisor before the division. An integer division by zero is a processor exception, and it closes the client

</details>
<!-- checks:end -->

## See also

- [bit32](https://create.roblox.com/docs/reference/engine/libraries/bit32) in the Roblox docs
