# crypt.generatebytes

Makes random bytes and returns them as Base64 text. Its main use is a fresh IV for [crypt.encrypt](crypt.encrypt.md).

**Extended** | [Crypt](../README.md#crypt)

## Syntax

```luau
crypt.generatebytes(Size: number): string
```

## Example

```luau
local IV = crypt.generatebytes(16)
local Key = crypt.generatekey()
local Cipher = crypt.encrypt("hello", Key, IV, "CBC")

print(#IV) --> 24
print(#base64decode(IV)) --> 16
print(crypt.decrypt(Cipher, Key, IV, "CBC")) --> hello
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Size` | `number` | The number of random bytes before the encoding. 1 to 512 works in all executors that document a limit. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | Standard Base64 with `math.ceil(Size / 3) * 4` characters. It decodes to exactly `Size` bytes. |

## Behavior

- Each call gives new bytes from a secure generator.
- The text has one line and no spaces.
- UNC defines Base64. Volcano and Madium return the raw bytes instead, as [crypt.random](crypt.random.md) does, so a script for UNC gets a wrong IV there.
- A size of 0 gives an empty string in Volt and Orion. Real changes each size below 1 to 1.

## Errors

| When | What happens |
| --- | --- |
| `Size` is not a number | An error |
| `Size` is negative | An error in most executors. Real gives one byte |
| `Size` is above the limit | An error. Volt and Orion stop at 512 |

## How to build it

1. Read the size as a `double` and check its range before you cast it to `size_t`.
2. Fill a buffer with `BCryptGenRandom` and `BCRYPT_USE_SYSTEM_PREFERRED_RNG`.
3. Encode the buffer as Base64 without line breaks.

Usual mistakes:

- `Size` becomes the length of the text. `crypt.generatebytes(16)` then holds only 12 bytes, and AES refuses them as an IV.
- Random letters are encoded in place of random bytes. The text then has much less randomness than its length shows.
- OpenSSL and Crypto++ break the line after 64 or 72 characters if you do not turn this off.
- The value -1 is cast to `size_t`. It becomes the largest number, and the allocation fails or the client closes.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"crypt.generatebytes"}}
```

**Core checks (3)**

<details>
<summary>encodes exactly the requested number of bytes (RFC 4648)</summary>

**Expected:** the length of the text and the number of = signs match a size of 1, 2, 3, 16, 32, 100 and 512 bytes

**How to fix:** Make Size random bytes first, then encode them. Size is the number of bytes before the encoding, not the length of the text

</details>
<details>
<summary>contains only Base64 characters (RFC 4648 section 4)</summary>

**Expected:** 512 bytes give one line with only A-Z, a-z, 0-9, +, / and = at the end

**How to fix:** Use the standard alphabet and turn line breaks off: Base64Encoder(sink, false) in Crypto++, or BIO\_FLAGS\_BASE64\_NO\_NL in OpenSSL

</details>
<details>
<summary>returns new bytes on each call</summary>

**Expected:** 32 calls in a row give 32 different results of 16 bytes

**How to fix:** Call BCryptGenRandom with BCRYPT\_USE\_SYSTEM\_PREFERRED\_RNG for each call. Do not seed a generator with the time in each call

</details>

**Edge cases (2)**

<details>
<summary>makes bytes of all values</summary>

**Expected:** 512 decoded bytes have more than 150 different values (about 221 are normal)

**How to fix:** Encode raw random bytes. If you encode random letters or hexadecimal digits, each byte has only 4 to 6 bits of randomness

</details>
<details>
<summary>gives no default amount for zero or a negative size</summary>

**Expected:** the sizes 0 and -1 raise an error or give an empty string. One byte is also accepted, because Real documents it

**How to fix:** Check the range of the number before you cast it to size\_t. The value -1 becomes the largest size\_t, and the client can crash. Do not read 0 as "no size given"

</details>
<!-- checks:end -->

## See also

- [crypt.random](crypt.random.md) returns the raw bytes
- [crypt.generatekey](crypt.generatekey.md) makes a key of 32 bytes
