# crypt.encrypt

Encrypts a string with AES-256 and returns the ciphertext and the initialization vector (IV) as Base64. Use it to keep a file unreadable for people who do not have the key.

**Standard** | [Crypt](../README.md#crypt)

> [!NOTE]
> UNC documents the `crypt` library, but sUNC left it out: another script can replace these functions and read the data that you give to them. An executor without `crypt` has no defect. Do not trust these functions with a secret while unknown scripts run.

## Syntax

```luau
crypt.encrypt(Data: string, Key: string, IV: string?, Mode: string?): (string, string)
```

## Example

```luau
local Key = "YD3rEBXKcb4rc67whX13gR81LAc7YQjXLZgQowkU3/Q="
local IV = "AAECAwQFBgcICQoLDA0ODw=="

print((crypt.encrypt("test", Key, IV, "CBC"))) --> 3dbL59a+gemmDOZk15LVKA==

local Cipher, Used = crypt.encrypt("Settings = 5", Key)

print(#Used) --> 24
print(crypt.decrypt(Cipher, Key, Used, "CBC")) --> Settings = 5
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Data` | `string` | The raw bytes to encrypt. They are not Base64. |
| `Key` | `string` | 32 bytes as Base64, for example from [crypt.generatekey](crypt.generatekey.md). |
| `IV` | `string?` | 16 bytes as Base64, or 12 bytes for `GCM`. Without it, the function makes a random one. |
| `Mode` | `string?` | `"CBC"` (the default), `"ECB"`, `"CTR"`, `"CFB"`, `"OFB"` or `"GCM"`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Cipher` | `string` | The ciphertext as Base64. |
| `IV` | `string` | The IV of this call as Base64. It is not a secret, but you need it to decrypt. |

## Behavior

| Mode | Padding | Bytes of the ciphertext |
| --- | --- | --- |
| `CBC`, `ECB` | PKCS#7 | The next multiple of 16 above the data length |
| `CTR`, `CFB`, `OFB` | None | The data length |
| `GCM` | None | The data length and 16 bytes for the tag, which comes last |

- Only `GCM` finds changed data. Prefer it when the executor has it.
- `ECB` ignores the IV. Equal blocks give equal ciphertext, so it is a bad choice for real data.
- One key and IV must never encrypt two texts.
- Executors do not support the same modes. Real has `CBC`, `ECB` and `CTR`, and Athena has only `CBC`. Madium has other names: `AES-CBC`, `AES-GCM` and `AES-CTR`.
- UNC makes the IV optional and returns it as the second result. Athena and Saiko need the IV and return one result.
- A script that must run everywhere passes the IV and leaves out the mode, because each of these executors then uses CBC.
- `CFB` is CFB128 in most executors. Libraries with CFB8 give another ciphertext.

## Errors

| When | What happens |
| --- | --- |
| `Data` or `Key` is missing, or is not a string | An error |
| The key does not decode to 32 bytes | An error |
| The mode is not known | An error. Some executors return nil |

## How to build it

1. Decode `Key` and `IV` from Base64. Leave `Data` as it is.
2. Refuse a key that does not have 32 bytes.
3. When the IV is nil, make 16 bytes (12 for `GCM`) with `BCryptGenRandom`.
4. Encrypt, encode both results in one line, and return 2 values.

> [!TIP]
> The UNC script passes an IV of 32 bytes and expects that `crypt.decrypt` can read the text. If you accept a long IV, use its first 16 bytes in both functions.

Mistakes that the vectors find:

- The key text goes to AES without decoding. A round trip works, but no other program can read the text.
- The last block is filled with zero bytes, so a text that ends with a zero byte is damaged.
- A text of exactly 16 bytes gets no padding block.
- Every mode name runs `CBC`.
- The CTR counter carries over 4 or 8 bytes. SP 800-38A uses all 16.
- The encoder adds line breaks. Use `Base64Encoder(sink, false)` in Crypto++ or `BIO_FLAGS_BASE64_NO_NL` in OpenSSL.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"crypt.encrypt"}}
```

**Core checks (3)**

<details>
<summary>matches the AES-256 CBC vector of NIST SP 800-38A F.2.5</summary>

**Expected:** the NIST key, IV and plain text give the published ciphertext, one PKCS#7 block, and all of it in Base64

**How to fix:** Decode the key and the IV from Base64, but use the data as raw bytes. Then run AES-256 in CBC mode, which is the default when argument 4 is missing, and encode the result

</details>
<details>
<summary>pads with PKCS#7 (computed AES-256 CBC vectors)</summary>

**Expected:** 4 bytes give one block, and 16 bytes give two blocks, because a full block of padding follows

**How to fix:** Add N bytes with the value N, from 1 to 16. Add a full block when the data length is a multiple of 16, and never fill with zero bytes

</details>
<details>
<summary>encrypts the bytes after a zero byte (computed AES-256 CBC vector)</summary>

**Expected:** the three bytes a, 0, b are all in the ciphertext

**How to fix:** Read the data with luaL\_checklstring and use its length. strlen stops at the first zero byte, and the rest of the data is lost

</details>

**Edge cases (14)**

<details>
<summary>the mode CBC gives the same text as no mode (NIST SP 800-38A F.2.5)</summary>

**Expected:** a call with "CBC" as argument 4 gives the published CBC ciphertext

**How to fix:** Read argument 4 with luaL\_optstring and the default "CBC", so that both calls take the same way through your code

</details>
<details>
<summary>makes a new random IV when no IV is given</summary>

**Expected:** two calls with nil as the IV return two different IVs of 16 bytes, and two different ciphertexts

**How to fix:** When argument 3 is nil, make 16 bytes with BCryptGenRandom for each call and return them in Base64 as the second result. Nobody can decrypt the text without them

</details>
<details>
<summary>accepts the six modes of UNC</summary>

**Expected:** CBC, ECB, CTR, CFB, OFB and GCM give a result and no error

**How to fix:** Add the missing modes with the cipher classes of your library. In OpenSSL, each mode is one EVP\_CIPHER, such as EVP\_aes\_256\_ctr

</details>
<details>
<summary>ECB matches the published text (NIST SP 800-38A F.1.5)</summary>

**Expected:** the NIST plain text gives the published ECB ciphertext and one PKCS#7 block

**How to fix:** Read the mode from argument 4 and encrypt each block alone. ECB needs PKCS#7 padding, and it does not use the IV

</details>
<details>
<summary>CTR matches the published text (NIST SP 800-38A F.5.5)</summary>

**Expected:** the NIST plain text gives the published CTR ciphertext of 64 bytes

**How to fix:** Read the mode from argument 4. The IV is the first counter block, the counter is a big-endian number, and there is no padding

</details>
<details>
<summary>OFB matches the published text (NIST SP 800-38A F.4.5)</summary>

**Expected:** the NIST plain text gives the published OFB ciphertext of 64 bytes

**How to fix:** Read the mode from argument 4. Encrypt the last key stream block again for each new block, and add no padding

</details>
<details>
<summary>CFB matches the published text (NIST SP 800-38A F.3.17, or F.3.11 with 8 bits)</summary>

**Expected:** the NIST plain text gives the published CFB128 ciphertext. The CFB8 ciphertext is also accepted

**How to fix:** Read the mode from argument 4. Feed the last ciphertext block back into AES. .NET uses CFB8 if you do not set FeedbackSize to 128

</details>
<details>
<summary>adds the GCM tag after the ciphertext (NIST CAVP gcmEncryptExtIV256)</summary>

**Expected:** four NIST messages of 0, 13, 16 and 51 bytes give the ciphertext and then the tag of 16 bytes, in one Base64 text

**How to fix:** Append the 16-byte tag to the ciphertext before you encode it. Use the 12 bytes of the IV and the counter 00000001, and no additional data

</details>
<details>
<summary>adds no padding in CTR and OFB (computed AES-256 vectors)</summary>

**Expected:** 4 bytes of text give 4 bytes of ciphertext, and an empty text gives an empty ciphertext

**How to fix:** Pad only in CBC and ECB. The other modes make a key stream, so the ciphertext has the length of the data

</details>
<details>
<summary>carries the CTR counter over all 16 bytes (computed AES-256 vector)</summary>

**Expected:** a counter of 16 bytes 0xFF continues with 16 zero bytes

**How to fix:** Add 1 to the last byte and carry to the byte before it, up to the first byte. A 32-bit or 64-bit counter is wrong at this limit

</details>
<details>
<summary>returns the IV that it used</summary>

**Expected:** the second result is the given IV. Some executors return only the ciphertext, which is also accepted

**How to fix:** Return the IV of this call in Base64 as the second result. Do not return a new random IV or the raw bytes

</details>
<details>
<summary>refuses an unknown mode</summary>

**Expected:** the mode "XYZ" raises an error or gives nil, and never a ciphertext

**How to fix:** Raise an error for a mode that is not in the list. Do not fall back to CBC, because the script then gets another cipher than it asked for

</details>
<details>
<summary>refuses a short key</summary>

**Expected:** a key of 5 bytes raises an error or gives nil, and never a ciphertext

**How to fix:** Check that the decoded key has 32 bytes before you give it to AES. Without this check the cipher reads past the end of the key

</details>
<details>
<summary>encrypts 256 KiB in one line (NIST SP 800-38A F.2.5, then a computed last block)</summary>

**Expected:** 262144 bytes give 349548 characters of Base64 with no line breaks, the start is the NIST ciphertext, and the last block is correct

**How to fix:** Use a buffer that grows with the data, and chain all blocks. The last block is correct only if each block before it is. Turn line breaks off: Base64Encoder(sink, false) in Crypto++, or BIO\_FLAGS\_BASE64\_NO\_NL in OpenSSL

</details>
<!-- checks:end -->

## See also

- [crypt.decrypt](crypt.decrypt.md) reads the text again
- [crypt.generatekey](crypt.generatekey.md) and [crypt.generatebytes](crypt.generatebytes.md) make the key and the IV
