# crypt.hash

Calculates the digest of a string and returns it as hexadecimal text. Use it to see if a file changed, or to make a short fixed name for a long text. It is not suitable for passwords.

**Standard** | [Crypt](../README.md#crypt)

## Syntax

```luau
crypt.hash(Data: string, Algorithm: string): string
```

## Example

```luau
local function Fingerprint(Text)
    return string.lower(crypt.hash(Text, "sha256"))
end

print(string.lower(crypt.hash("abc", "md5"))) --> 900150983cd24fb0d6963f7d28e17f72
print(#Fingerprint("abc")) --> 64
print(Fingerprint("version 1") == Fingerprint("version 2")) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | The bytes to hash. Zero bytes count, and an empty string is legal. |
| `Algorithm` | `string` | The name of the algorithm. Write it in lower case. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Digest` | `string` | Two hexadecimal digits for each byte. Some executors use upper case, so call `string.lower` before you compare. |

## Behavior

| Algorithm | Characters | Support |
| --- | --- | --- |
| `md5` | 32 | UNC. Athena does not have it |
| `sha1` | 40 | UNC |
| `sha256` | 64 | UNC |
| `sha3-256` | 64 | UNC. Velocity and Madium do not have it |
| `sha384` | 96 | UNC |
| `sha512` | 128 | UNC |
| `sha3-512` | 128 | UNC. Velocity and Madium do not have it |
| `sha3-224` | 56 | UNC, but some executors do not have it |
| `sha224` | 56 | Volt, Real and others |
| `sha3-384` | 96 | Volt, Real and others |
| `blake2b` | 128 | Volt, which also takes a key as argument 3 |

- `md5` and `sha1` are broken for security. Use them only when another program needs them.
- The names are in lower case in UNC and Real, and in upper case on the Volt pages. A good function accepts both.

## Errors

| When | What happens |
| --- | --- |
| `Data` is missing, or is not a string | An error |
| `Algorithm` is missing | An error. Real uses `sha256` |
| The algorithm is not known | An error. Some executors return nil |

## How to build it

1. Convert the name to lower case and change `_` to `-`. Then find it in a table.
2. Hash the data with its length from `luaL_checklstring`.
3. Print each byte as `unsigned char` with `%02x`.

`BCryptHash` has MD5, SHA-1 and SHA-2, and new versions of Windows 11 also have SHA-3. Crypto++ and OpenSSL have all of them.

> [!WARNING]
> Do not fall back to SHA-256 for an unknown name. The script then gets a wrong value and no error.

Usual mistakes:

- The length comes from `strlen`, so `"a\0b"` gives the digest of `"a"`.
- `%x` prints one digit for a byte below 0x10, and the text is too short.
- `sha3-256` uses `Keccak_256`. The final standard has another padding byte, so every digest differs.
- `sha384` is a cut `sha512`. SHA-384 has its own initial values.

One check hashes random bytes and compares the result with `EncodingService:ComputeBufferHash` of Roblox.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"crypt.hash"}}
```

**Core checks (5)**

<details>
<summary>matches the digests of abc in NIST FIPS 180-4</summary>

**Expected:** sha1, sha256, sha384 and sha512 of "abc" are the published values

**How to fix:** Select the algorithm from argument 2 and give the raw bytes of argument 1 to it. A digest that is short has a byte below 0x10 that was printed with %x, so use %02x on an unsigned char

</details>
<details>
<summary>returns hexadecimal text</summary>

**Expected:** a sha256 digest is 64 hexadecimal digits, in upper or lower case

**How to fix:** Write each of the 32 digest bytes as two digits. Do not return the raw bytes (32 characters) or Base64 (44 characters)

</details>
<details>
<summary>hashes the bytes after a zero byte (computed SHA-256 vector)</summary>

**Expected:** sha256 of the three bytes a, 0, b covers all three bytes

**How to fix:** Read the data with luaL\_checklstring and use its length. strlen and a std::string made from a char pointer stop at the first zero byte

</details>
<details>
<summary>hashes random data like Roblox (EncodingService)</summary>

**Expected:** sha256 of random bytes, of other random bytes and of the first bytes again gives the digests of EncodingService:ComputeBufferHash

**How to fix:** Calculate each digest from the data of this call, and reset the hash state first. A shared context that keeps the last data gives a new digest each time, and a cached result gives an old one

</details>
<details>
<summary>gives the right result for new random data</summary>

**Expected:** the sha256 digest of data that nobody has seen before is right

**How to fix:** Hash the bytes of this call. A table of known digests does not have new data

</details>

**Edge cases (11)**

<details>
<summary>accepts the lower-case names of the UNC standard</summary>

**Expected:** the names sha1, sha256, sha384, sha512, sha3-256 and sha3-512 work as they are written here. MD5 has its own check

**How to fix:** Compare the algorithm name without case, and treat \_ as -. Scripts that follow UNC write the names in lower case with a dash

</details>
<details>
<summary>hashes an empty string (NIST CAVP)</summary>

**Expected:** the empty string has the published digest of each algorithm

**How to fix:** Do not return early or raise an error when the length is 0. Run the final step of the hash with no data

</details>
<details>
<summary>hashes binary messages (NIST CAVP short messages)</summary>

**Expected:** four binary messages from the NIST test files, each with a zero byte, have the listed digests

**How to fix:** Pass the bytes without a text conversion. UTF-8 conversion, trimming and strlen all change binary data

</details>
<details>
<summary>hashes all 256 byte values (computed vectors)</summary>

**Expected:** the 256 bytes from 0 to 255 give the correct digest of each algorithm

**How to fix:** Load the message bytes as unsigned char. A signed char changes each byte above 127 when it is shifted into a word

</details>
<details>
<summary>pads correctly at the block edge (computed vectors)</summary>

**Expected:** messages of 55, 56 and 64 bytes (111, 112 and 128 for sha384 and sha512) have the correct digests

**How to fix:** Add one more block when less than 8 bytes remain for the length field, or less than 16 bytes in SHA-384 and SHA-512

</details>
<details>
<summary>supports MD5 (RFC 1321, then computed vectors)</summary>

**Expected:** md5 of "abc", of an empty string, of all 256 byte values and of 55, 56 and 64 bytes gives the correct digests

**How to fix:** Add MD5, because UNC names it in its list. It is only for old scripts and for checksums of files, not for security

</details>
<details>
<summary>implements SHA-3 and not Keccak (computed FIPS 202 vectors)</summary>

**Expected:** sha3-256 and sha3-512 of "abc" use the padding of the final FIPS 202 standard

**How to fix:** Use the domain byte 0x06. In Crypto++ use SHA3\_256 and SHA3\_512, not Keccak\_256 and Keccak\_512

</details>
<details>
<summary>gives a correct digest or no digest for optional names (FIPS 180-4, FIPS 202 and RFC 7693)</summary>

**Expected:** sha224, sha3-224, sha3-384 and blake2b (64 bytes, no key) give the correct digest of "abc", or raise an error if they are not supported

**How to fix:** Do not map a name that you do not support to a similar algorithm. Raise an error, or add the real algorithm

</details>
<details>
<summary>refuses an unknown algorithm</summary>

**Expected:** the name "not-a-hash" raises an error or gives nil, and never a digest

**How to fix:** Remove the default branch of the algorithm lookup. A silent fallback to another hash gives digests that no other program can check

</details>
<details>
<summary>refuses data that is not text</summary>

**Expected:** nil and a table as the data raise an error

**How to fix:** Read argument 1 with luaL\_checklstring. lua\_tolstring gives a null pointer for these types, and the result is a crash or the digest of an empty string

</details>
<details>
<summary>hashes one million bytes (RFC 6234 test 3)</summary>

**Expected:** sha256 of one million letters a is the published value

**How to fix:** Count the message length in a 64-bit value and in bits. Do not copy the data to a buffer of a fixed size on the stack

</details>
<!-- checks:end -->

## See also

- [crypt.hmac](crypt.hmac.md) adds a secret key
