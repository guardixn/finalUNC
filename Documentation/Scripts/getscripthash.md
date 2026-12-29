# getscripthash

Returns the SHA-384 hash of the bytecode of a script. Use it to see if two scripts have the same code, or if an update changed a script.

**Standard** | Scripts

## Syntax

```luau
getscripthash(Script: BaseScript | ModuleScript): string?
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Script` | `BaseScript \| ModuleScript` | The script to hash |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Hash` | `string?` | 96 hexadecimal characters, or `nil` if the script has no code |

## Behavior

- Only the code counts. The name, the parent and the state of the script do not change the hash.
- One changed number in the code gives another hash.
- You cannot compare hashes from two executors. sUNC hashes the wrapped bytecode that Roblox sends, and other executors hash the result of `getscriptbytecode`.
- The letters can be lowercase or uppercase.

## Errors

| When | What happens |
| --- | --- |
| The argument is an instance that is not a script | `nil` or an error |
| The argument is not an instance | An error |

## Example

```luau
local Animate = game:GetService("Players").LocalPlayer.Character.Animate

print(#getscripthash(Animate)) -- 96
print(getscripthash(Animate) == getscripthash(Animate:Clone())) -- true
print(getscripthash(Instance.new("LocalScript"))) -- nil
```

## Notes for executor developers

Take the bytecode with its real size, run SHA-384 over it, and write each of the 48 bytes as two hexadecimal characters.

> [!WARNING]
> A hash function that takes a C string stops at the first zero byte. Two versions of a script that differ only in a number then get the same hash.

- Return `nil` for a script without code. The hash of an empty string starts with `38b060a7` and looks like a real result.
- Do not hash the loaded function. The VM writes cache slots into its instructions while the code runs.
- The length shows the usual mistake: 48 is the raw digest, 64 is SHA-256 and 128 is SHA-512.

## What finalUNC checks

finalUNC makes two copies of each of a few scripts and gives all of them the same name and no parent. Two copies of one script must have the same hash, and all others must differ. In the finalUNC lobby these scripts are modules that differ only in one word of an inner function. In other games they are the default scripts of Roblox.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns 96 hexadecimal characters | Core | the hash of a module is a string of 96 characters from 0-9 and a-f, in lowercase or uppercase | Use SHA-384 and write each of its 48 bytes as two hexadecimal characters. 48 characters is the raw digest, 64 is SHA-256 and 128 is SHA-512 |
| gives the same hash again | Core | two calls on one script give equal hashes | Start each hash with a new state, and hash only the bytecode. Do not add a pointer, a random value or a time |
| different code gives a different hash | Core | two modules with different code give different hashes | Hash all bytes of the bytecode with its real size. A hash of a C string stops at the first zero byte |
| knows the code and nothing else | Core | copies of the default LocalScripts, all without a parent and with the same name: two copies of one script have the same hash, and copies of different scripts have different ones. In the finalUNC lobby these are modules that differ only in a text of an inner function | Hash the bytecode that the engine stores for each script. A hash of the name, of the class or of the value that require gives cannot tell these copies apart |
| hashes a LocalScript | Core | a LocalScript with code gives a hash of 96 characters | The bytecode field has another offset in LocalScript than in ModuleScript. Select the offset by the class of the script |
| depends only on the code | Core | two copies of a module with different names give equal hashes | Hash the bytecode and nothing else. Do not add the name, the path or the pointer of the instance |
| shows a small change of the code | Strict | two game modules with the same source give equal hashes, and one with another number gives another hash | Hash all bytes of the bytecode. The number is stored after the string table, so a hash that ends at the first zero byte is the same for all three modules |
| stays the same after the module runs | Strict | the hash of a module is equal before and after require | Hash the bytecode that the script holds. Do not hash the loaded function or its proto, because they change when the code runs |
| a script without code has no hash | Strict | a new LocalScript and a new ModuleScript give nil | If the script has no bytecode, return nil. Do not hash an empty string. That hash starts with 38b060a7 |
| an instance that is not a script has no hash | Strict | a Folder gives an error or nil | Check the class before you read the bytecode field. In another class the same offset holds unrelated memory |
| rejects values that are not instances | Strict | nil and a number raise an error | Check that argument 1 is an Instance before you read its pointer. Without this check the client can crash |
<!-- checks:end -->

## See also

- [`getscriptbytecode`](getscriptbytecode.md): the bytes behind the hash
- [`getfunctionhash`](../Closures/getfunctionhash.md): the hash of one function
- [`crypt.hash`](../Crypt/crypt.hash.md): hashes any text
