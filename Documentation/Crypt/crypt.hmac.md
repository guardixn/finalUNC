# crypt.hmac

Calculates an authentication code (HMAC, RFC 2104) for a string with a secret key. Only somebody with the same key can make or check the code, so web services use it to sign requests.

**Extended** | [Crypt](../README.md#crypt)

> [!WARNING]
> The argument order is not the same everywhere. Volt, Real, Solara and Lynx take the key first and return Base64. Athena and Velocity take the data first and return hexadecimal text. Potassium and Wave take the key first, and their docs do not name the encoding.

## Syntax

```luau
crypt.hmac(Key: string, Data: string, Algorithm: string): string
```

## Example

This script finds the order one time and then works in each executor.

```luau
local Known = "W9zBRr9gdU5qBCQmCJV1x1oAPwidJzmDnexYuWTsOEM="
local IsKeyFirst = crypt.hmac("Jefe", "what do ya want for nothing?", "sha256") == Known

local function Sign(Key, Data)
    if IsKeyFirst then
        return crypt.hmac(Key, Data, "sha256")
    end

    return crypt.hmac(Data, Key, "sha256")
end

print(Sign("Jefe", "what do ya want for nothing?")) --> W9zBRr9gdU5qBCQmCJV1x1oAPwidJzmDnexYuWTsOEM=
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Key` | `string` | The secret key as raw bytes. Unlike the key of `crypt.encrypt`, it is not Base64. |
| `Data` | `string` | The bytes to sign. |
| `Algorithm` | `string` | The hash, such as `"sha256"`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Code` | `string` | The code as Base64 with padding, or as hexadecimal text. |

## Behavior

- `md5`, `sha1`, `sha256`, `sha384` and `sha512` work in all executors that give a list. Other names depend on the executor.
- A key that is longer than the hash block is hashed first. The block has 64 bytes for `md5`, `sha1` and `sha256`, and 128 bytes for `sha384` and `sha512`.
- Zero bytes count in the key and in the data.
- The RFC allows an empty key, but some crypto libraries refuse it.

## Errors

| When | What happens |
| --- | --- |
| The key or the data is missing, or is not a string | An error |
| `Algorithm` is missing | An error. Real uses `sha256` |
| The algorithm is not known | An error. Some executors return nil |

## How to build it

Use `(Key, Data)` and Base64 for a new executor, because most scripts expect this form.

1. Read all three arguments with `luaL_checklstring` and keep the lengths.
2. Use the HMAC class of your library: `BCRYPT_ALG_HANDLE_HMAC_FLAG` in CNG, `HMAC<SHA256>` in Crypto++, or `HMAC()` in OpenSSL.
3. Encode the raw bytes. A `sha256` code has 44 characters in Base64.

Without a library, the formula is `H((K xor 0x5c...) + H((K xor 0x36...) + Data))`. `K` is the key, filled with zero bytes to the block size.

Usual mistakes:

- The result is a plain hash of the key and the data. This is not an HMAC, and it is not safe.
- A long key is cut to the block size and not hashed.
- `sha512` uses a block of 64 bytes.
- The hexadecimal text is encoded as Base64.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"crypt.hmac"}}
```

**Core checks (3)**

<details>
<summary>matches RFC 4231 test case 2</summary>

**Expected:** the key "Jefe" gives the published HMAC-SHA-256 code. The order (Data, Key) and hexadecimal text are also accepted, because no standard defines them

**How to fix:** Read the key from argument 1 and the data from argument 2, which is the order of Volt, Real and Solara. Build H((K xor 0x5c) + H((K xor 0x36) + data)), then encode the 32 raw bytes as Base64

</details>
<details>
<summary>uses a binary key as it is (RFC 4231 test case 1)</summary>

**Expected:** a key of 20 bytes with the value 0x0B gives the published code

**How to fix:** Use the bytes of the key without a change. The key of crypt.hmac is not Base64, unlike the key of crypt.encrypt

</details>
<details>
<summary>gives a different code for a different key</summary>

**Expected:** two keys give two codes for the same data

**How to fix:** Mix the key into the inner and the outer hash. A code without the key protects nothing

</details>

**Edge cases (7)**

<details>
<summary>reads long binary data (RFC 4231 test cases 3 and 4)</summary>

**Expected:** 50 bytes of 0xDD and 50 bytes of 0xCD give the published codes

**How to fix:** Pass the data as unsigned bytes with their length. The inner hash covers one 64-byte key block and then all data bytes

</details>
<details>
<summary>hashes a key that is longer than the block (RFC 4231 test cases 6 and 7)</summary>

**Expected:** a key of 131 bytes gives the published codes for sha256 and sha512

**How to fix:** Replace a key that is longer than the block with its own digest. Do not cut it to the block size

</details>
<details>
<summary>hashes the key only above 64 bytes (computed RFC 2104 vectors)</summary>

**Expected:** a key of exactly 64 bytes stays as it is, and a key of 65 bytes is hashed first

**How to fix:** Compare the key length with "larger than", not "larger than or equal to", the block size

</details>
<details>
<summary>supports md5 and sha1 (RFC 2202 test cases 1 and 2)</summary>

**Expected:** HMAC-MD5 and HMAC-SHA-1 give the published codes

**How to fix:** Use the algorithm from argument 3 for the inner hash and for the outer hash. Both have a block of 64 bytes

</details>
<details>
<summary>uses a block of 128 bytes for sha384 and sha512 (RFC 4231 test cases 1 and 2)</summary>

**Expected:** HMAC-SHA-384 and HMAC-SHA-512 give the published codes

**How to fix:** Fill the key to the block size of the algorithm. SHA-384 and SHA-512 have a block of 128 bytes, not 64

</details>
<details>
<summary>reads the key and the data after a zero byte (computed vector)</summary>

**Expected:** a zero byte in the key and in the data counts as a normal byte

**How to fix:** Read both arguments with luaL\_checklstring and keep both lengths. strlen stops at the first zero byte

</details>
<details>
<summary>refuses an unknown algorithm</summary>

**Expected:** the name "not-a-hash" raises an error or gives nil, and never a code

**How to fix:** Remove the default branch of the algorithm lookup. A silent fallback gives codes that no other program can check

</details>
<!-- checks:end -->

## See also

- [crypt.hash](crypt.hash.md) works without a key
- [request](../Network/request.md) sends the signed data
