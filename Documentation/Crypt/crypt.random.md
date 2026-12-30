# crypt.random

Returns raw random bytes from a secure generator. Use it for tokens and salts. To print or store the bytes as text, use [crypt.generatebytes](crypt.generatebytes.md).

**Extended** | [Crypt](../README.md#crypt) | Also named `syn.crypt.random`

> [!NOTE]
> UNC and sUNC do not describe this function. Volt, Real, Potassium, Saiko and others document it.

## Syntax

```luau
crypt.random(Length: number): string
```

## Example

```luau
local Token = crypt.random(32)

print(#Token) --> 32
print(Token == crypt.random(32)) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Length` | `number` | The number of bytes. 1 to 512 works in all executors that document a limit. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Bytes` | `string` | A string with exactly `Length` bytes. |

## Behavior

- Each call gives new bytes.
- The bytes usually have all values from 0 to 255. Saiko calls them random characters, so do not depend on values above 127.
- Volt and Orion return an empty string for 0. Other docs do not define this case.

## Errors

| When | What happens |
| --- | --- |
| `Length` is negative, or is not a number | An error |
| `Length` is above the limit | An error. Volt and Orion stop at 512 |

## How to build it

1. Check the range of the `double` value. In C++, the cast of NaN or of a negative number to an unsigned type gives no useful value.
2. Fill the buffer with `BCryptGenRandom(nullptr, Buffer, Length, BCRYPT_USE_SYSTEM_PREFERRED_RNG)`.
3. Push it with `lua_pushlstring(L, Buffer, Length)`.

Usual mistakes:

- `lua_pushstring` cuts the result. Most results of 512 bytes contain a zero byte.
- `srand(time(0))` runs in each call, so all calls in one second give the same bytes.
- The bytes come back as Base64 or hexadecimal, and the text is too long.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"crypt.random"}}
```

**Core checks (3)**

<details>
<summary>returns the requested number of bytes</summary>

**Expected:** the lengths 1, 16, 33 and 512 give strings of exactly that length

**How to fix:** Return the raw buffer with lua\_pushlstring(L, Buffer, Length). A longer result means that the bytes were encoded as Base64 or hexadecimal

</details>
<details>
<summary>returns a new value on each call</summary>

**Expected:** 32 calls in a row give 32 different strings of 16 bytes

**How to fix:** Call BCryptGenRandom with BCRYPT\_USE\_SYSTEM\_PREFERRED\_RNG for each call. A generator that is seeded with the time in each call repeats its output

</details>
<details>
<summary>uses many byte values</summary>

**Expected:** 512 random bytes have more than 32 different values

**How to fix:** Fill each byte from the secure generator. Hexadecimal digits have only 16 values, and a constant or a repeated pattern has less

</details>

**Edge cases (3)**

<details>
<summary>keeps the length when a random byte is zero</summary>

**Expected:** 20 calls with a length of 512 each give exactly 512 bytes

**How to fix:** Do not use lua\_pushstring or strlen on random bytes. About 86 percent of all 512-byte results have a zero byte, and the string ends there

</details>
<details>
<summary>refuses a negative length</summary>

**Expected:** crypt.random(-1) raises an error

**How to fix:** Check the range of the number before you cast it to size\_t. The value -1 becomes the largest size\_t, and the allocation fails or the client crashes

</details>
<details>
<summary>gives an empty string for zero, or refuses it</summary>

**Expected:** crypt.random(0) gives an empty string or raises an error

**How to fix:** Do not treat 0 as "no length given". A default length is a surprise for a script that calculates the length

</details>
<!-- checks:end -->

## See also

- [crypt.generatebytes](crypt.generatebytes.md) returns Base64
