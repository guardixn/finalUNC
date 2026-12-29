# crypt.generatekey

Makes a random AES-256 key as Base64 text. [crypt.encrypt](crypt.encrypt.md) and [crypt.decrypt](crypt.decrypt.md) take this text without a change.

**Extended** | Crypt

## Syntax

```luau
crypt.generatekey(): string
```

## Parameters

None. Potassium has an optional key length, which other executors do not have.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Key` | `string` | 44 characters of Base64. They decode to 32 bytes. |

## Behavior

- Each call gives a new key.
- The executor does not store the key. Save it yourself, or the data is lost.

## Errors

The function has no documented errors.

## Example

```luau
local Key = crypt.generatekey()
local Cipher, IV = crypt.encrypt("hello", Key)

print(#Key) --> 44
print(crypt.decrypt(Cipher, Key, IV, "CBC")) --> hello
```

## Notes for executor developers

Call `BCryptGenRandom` for 32 bytes in each call, then encode them as Base64.

Usual mistakes:

- The key has 32 characters and not 32 bytes. It decodes to 24 bytes, so AES uses a shorter key or refuses it.
- The key has 16 bytes, which is AES-128.
- One key is made when the executor starts, and every call returns it.
- The key is made of letters. Each byte then has only about 6 random bits.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns 32 bytes as Base64 (RFC 4648) | Core | the key has 44 characters: 43 Base64 characters and one = sign | Make 32 random bytes, then encode them. 32 characters are only 24 bytes, 24 characters are a 128-bit key, and 64 characters are hexadecimal |
| returns a new key on each call | Core | 32 calls in a row give 32 different keys | Make the key inside the function with BCryptGenRandom. Do not make one key when the executor starts, and do not seed with the time |
| works with crypt.encrypt and crypt.decrypt | Core | crypt.encrypt accepts the key without a change, and crypt.decrypt gives the text back with it | Use the same Base64 alphabet and the same key size in the three functions: 32 bytes, encoded one time |
| makes keys from random bytes | Strict | 32 decoded keys (1024 bytes) have more than 200 different byte values (about 251 are normal) | Encode raw random bytes. If you encode random letters or hexadecimal digits, the key has much less than 256 bits of randomness |
<!-- checks:end -->

## See also

- [crypt.encrypt](crypt.encrypt.md) uses the key
- [crypt.generatebytes](crypt.generatebytes.md) makes other amounts of random bytes
