# crypt.decrypt

Decrypts a ciphertext of [crypt.encrypt](crypt.encrypt.md) and returns the original bytes. The key, the IV and the mode must be the ones of the encryption.

**Extended** | [Crypt](../README.md#crypt)

## Syntax

```luau
crypt.decrypt(Data: string, Key: string, IV: string, Mode: string?): string
```

## Example

```luau
local Key = "YD3rEBXKcb4rc67whX13gR81LAc7YQjXLZgQowkU3/Q="
local IV = "AAECAwQFBgcICQoLDA0ODw=="

print(crypt.decrypt("3dbL59a+gemmDOZk15LVKA==", Key, IV, "CBC")) --> test

local Success = pcall(crypt.decrypt, "3dbL59a+gemmDOZk15LV", Key, IV, "CBC")

print(Success) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | The ciphertext as Base64. In `GCM` mode its last 16 bytes are the tag. |
| `Key` | `string` | 32 bytes as Base64. |
| `IV` | `string` | The IV of the encryption as Base64. Real needs it for `ECB` too, although that mode does not use it. |
| `Mode` | `string?` | The mode of the encryption. The default is `"CBC"`, but UNC and Saiko require the argument, so always give it. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Text` | `string` | The original bytes. They are not Base64. |

## Behavior

- `CBC` and `ECB` check the PKCS#7 padding and remove it.
- `GCM` checks the tag first. If one bit of the message differs, no text comes back.
- With a wrong key, `CBC` usually raises an error. In about 1 of 256 cases the padding looks correct by accident, and wrong bytes come back.
- With a wrong key, `CTR`, `CFB` and `OFB` always give wrong bytes without an error.
- Real decrypts only `CBC` and `ECB`, although it can encrypt with `CTR`. Athena has only `CBC`, and Madium names the modes `AES-CBC`, `AES-GCM` and `AES-CTR`.
- Without a mode, all of them use CBC.

## Errors

| When | What happens |
| --- | --- |
| An argument is missing, or is not a string | An error |
| The data in `CBC` or `ECB` is not a multiple of 16 bytes | An error or nil |
| The padding or the `GCM` tag is wrong | An error or nil |
| The mode is not known | An error or nil |

## How to build it

1. Decode `Data`, `Key` and `IV` from Base64.
2. Decrypt with the selected mode.
3. For `CBC` and `ECB`, read the last byte `N`. It must be from 1 to 16, and the last `N` bytes must all be `N`.
4. Push the rest with `lua_pushlstring`.

> [!WARNING]
> Crypto++ throws `InvalidCiphertext` for bad padding and `HashVerificationFailed` for a bad tag. A C++ exception that leaves the function closes the client. Catch it, then call `luaL_error`.

Usual mistakes:

- `lua_pushstring` ends the text at the first zero byte.
- All zero bytes at the end are removed as if they were padding.
- `CTR`, `CFB` or `OFB` runs the AES decryption. These modes use the AES encryption in both directions.
- `CFB` feeds back the plain text, so only the first 16 bytes are correct.
- `GCM` returns the text before it checks the tag.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"crypt.decrypt"}}
```

**Core checks (5)**

<details>
<summary>decrypts the AES-256 CBC vector of NIST SP 800-38A F.2.6</summary>

**Expected:** the published ciphertext with a PKCS#7 block gives the 64 raw bytes of the NIST plain text

**How to fix:** Decode the data, the key and the IV from Base64, run AES-256 in CBC mode, which is the default when argument 4 is missing, remove the padding, and return the raw bytes

</details>
<details>
<summary>removes the padding (computed AES-256 CBC vectors)</summary>

**Expected:** one block gives "test" with 4 bytes, and two blocks give 16 bytes

**How to fix:** Read the last byte N, check that the last N bytes all have the value N, then remove them. Do not return the padding, and do not encode the result

</details>
<details>
<summary>returns the bytes after a zero byte (computed AES-256 CBC vector)</summary>

**Expected:** the result is the three bytes a, 0, b

**How to fix:** Push the result with lua\_pushlstring and its length. lua\_pushstring stops at the first zero byte

</details>
<details>
<summary>gives back the text of crypt.encrypt</summary>

**Expected:** random bytes of the lengths 1, 15, 16, 17 and 100 come back without a change

**How to fix:** Use the same key decoding, the same default values and the same padding in crypt.encrypt and crypt.decrypt

</details>
<details>
<summary>does not give the text for a wrong key</summary>

**Expected:** another key raises an error or gives other bytes, and never the original text

**How to fix:** Use the key of this call. Do not keep the last key or the last plain text in a cache

</details>

**Edge cases (12)**

<details>
<summary>the mode CBC gives the same text as no mode (NIST SP 800-38A F.2.6)</summary>

**Expected:** a call with "CBC" as argument 4 decrypts the published CBC ciphertext

**How to fix:** Read argument 4 with luaL\_optstring and the default "CBC", as crypt.encrypt does

</details>
<details>
<summary>accepts the six modes of UNC</summary>

**Expected:** CBC, ECB, CTR, CFB, OFB and GCM give a result and no error

**How to fix:** Add the missing modes with the cipher classes of your library. A script must be able to read each text that crypt.encrypt makes, so support the same modes in both functions

</details>
<details>
<summary>ECB reads the published text (NIST SP 800-38A F.1.6)</summary>

**Expected:** the published ECB ciphertext gives the NIST plain text

**How to fix:** Read the mode from argument 4, decrypt each block alone, and remove the PKCS#7 padding. ECB does not use the IV

</details>
<details>
<summary>CTR reads the published text (NIST SP 800-38A F.5.6)</summary>

**Expected:** the published CTR ciphertext gives the NIST plain text

**How to fix:** Run the AES encryption, not the AES decryption, on the counter blocks, and XOR the result with the data. Do not look for padding

</details>
<details>
<summary>OFB reads the published text (NIST SP 800-38A F.4.6)</summary>

**Expected:** the published OFB ciphertext gives the NIST plain text

**How to fix:** Make the same key stream as in the encryption, with the AES encryption, and XOR it with the data. Do not look for padding

</details>
<details>
<summary>CFB reads the published text (NIST SP 800-38A F.3.18, or F.3.12 with 8 bits)</summary>

**Expected:** the published CFB128 ciphertext gives the NIST plain text. An executor with CFB8 can read the CFB8 ciphertext instead

**How to fix:** Feed the ciphertext back into AES, not the plain text. If only the first 16 bytes are correct, the feedback is wrong

</details>
<details>
<summary>reads GCM messages with a valid tag (NIST CAVP gcmEncryptExtIV256)</summary>

**Expected:** four NIST messages of 0, 13, 16 and 51 bytes give their plain text

**How to fix:** Take the last 16 bytes of the decoded data as the tag, and decrypt only the bytes before it

</details>
<details>
<summary>refuses a changed GCM message (NIST CAVP row with one changed bit)</summary>

**Expected:** a changed tag and a changed ciphertext both raise an error or give nil, and no text comes back

**How to fix:** Compare the tag before you return the text, and raise an error if it differs. In OpenSSL check the result of EVP\_DecryptFinal\_ex, and in Crypto++ catch HashVerificationFailed

</details>
<details>
<summary>refuses data that is not whole blocks</summary>

**Expected:** 15 bytes in CBC mode raise an error or give nil

**How to fix:** Check that the decoded length is a multiple of 16 before you decrypt. Without this check the cipher reads after the end of the buffer

</details>
<details>
<summary>refuses a short key</summary>

**Expected:** a key of 5 bytes raises an error or gives nil

**How to fix:** Check that the decoded key has 32 bytes before you give it to AES. Without this check the cipher reads past the end of the key

</details>
<details>
<summary>refuses bad padding (computed AES-256 CBC blocks)</summary>

**Expected:** a block that ends with a zero byte, and a block that ends with the bytes 3 and 2, raise an error or give nil

**How to fix:** The last byte must be from 1 to 16, and each padding byte must have this value. Raise an error with luaL\_error, and catch the C++ exception of the library first

</details>
<details>
<summary>keeps zero bytes at the end of the text</summary>

**Expected:** a text that ends with two zero bytes comes back with both of them

**How to fix:** Remove only the PKCS#7 padding. Code that removes all zero bytes at the end destroys binary data

</details>
<!-- checks:end -->

## See also

- [crypt.encrypt](crypt.encrypt.md) lists the modes and explains the status of the `crypt` library
