# getscripthash

Returns the SHA-384 hash of the bytecode of a script. Use it to see if two scripts have the same code, or if an update changed a script.

**Standard** | [Scripts](../README.md#scripts)

## Syntax

```luau
getscripthash(Script: BaseScript | ModuleScript): string?
```

## Example

```luau
local Animate = game:GetService("Players").LocalPlayer.Character.Animate

print(#getscripthash(Animate)) -- 96
print(getscripthash(Animate) == getscripthash(Animate:Clone())) -- true
print(getscripthash(Instance.new("LocalScript"))) -- nil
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

## How to build it

Take the bytecode with its real size, run SHA-384 over it, and write each of the 48 bytes as two hexadecimal characters.

> [!WARNING]
> A hash function that takes a C string stops at the first zero byte. Two versions of a script that differ only in a number then get the same hash.

- Return `nil` for a script without code. The hash of an empty string starts with `38b060a7` and looks like a real result.
- Do not hash the loaded function. The VM writes cache slots into its instructions while the code runs.
- The length shows the usual mistake: 48 is the raw digest, 64 is SHA-256 and 128 is SHA-512.

## What finalUNC checks

finalUNC makes two copies of each of a few scripts and gives all of them the same name and no parent. Two copies of one script must have the same hash, and all others must differ. In the finalUNC lobby these scripts are modules that differ only in one word of an inner function. In other games they are the default scripts of Roblox.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getscripthash"}}
```

**Core checks (7)**

<details>
<summary>returns 96 hexadecimal characters</summary>

**Expected:** the hash of a module is a string of 96 characters from 0-9 and a-f, in lowercase or uppercase

**How to fix:** Use SHA-384 and write each of its 48 bytes as two hexadecimal characters. 48 characters is the raw digest, 64 is SHA-256 and 128 is SHA-512

</details>
<details>
<summary>gives the same hash again</summary>

**Expected:** two calls on one script give equal hashes

**How to fix:** Start each hash with a new state, and hash only the bytecode. Do not add a pointer, a random value or a time

</details>
<details>
<summary>different code gives a different hash</summary>

**Expected:** two modules with different code give different hashes

**How to fix:** Hash all bytes of the bytecode with its real size. A hash of a C string stops at the first zero byte

</details>
<details>
<summary>knows the code and nothing else</summary>

**Expected:** copies of the default LocalScripts, all without a parent and with the same name: two copies of one script have the same hash, and copies of different scripts have different ones. In the finalUNC lobby these are modules that differ only in a text of an inner function

**How to fix:** Hash the bytecode that the engine stores for each script. A hash of the name, of the class or of the value that require gives cannot tell these copies apart

</details>
<details>
<summary>hashes a LocalScript</summary>

**Expected:** a LocalScript with code gives a hash of 96 characters

**How to fix:** The bytecode field has another offset in LocalScript than in ModuleScript. Select the offset by the class of the script

</details>
<details>
<summary>depends only on the code</summary>

**Expected:** two copies of a module with different names give equal hashes

**How to fix:** Hash the bytecode and nothing else. Do not add the name, the path or the pointer of the instance

</details>
<details>
<summary>finds the scripts with the same code</summary>

**Expected:** for twelve scripts of the finalUNC lobby, the hash is the same exactly when the code is the same

**How to fix:** Hash the bytecode of the script. The name, the position and the Instance itself must not change the hash

</details>

**Edge cases (6)**

<details>
<summary>accepts a Script that runs on the client</summary>

**Expected:** in the finalUNC lobby, a Script with the RunContext Client gives a hash

**How to fix:** Do not refuse the class Script. With the RunContext Client it is on the client with its bytecode, and many games use it in place of a LocalScript

</details>
<details>
<summary>shows a small change of the code</summary>

**Expected:** two game modules with the same source give equal hashes, and one with another number gives another hash

**How to fix:** Hash all bytes of the bytecode. The number is stored after the string table, so a hash that ends at the first zero byte is the same for all three modules

</details>
<details>
<summary>stays the same after the module runs</summary>

**Expected:** the hash of a module is equal before and after require

**How to fix:** Hash the bytecode that the script holds. Do not hash the loaded function or its proto, because they change when the code runs

</details>
<details>
<summary>a script without code has no hash</summary>

**Expected:** a new LocalScript and a new ModuleScript give nil

**How to fix:** If the script has no bytecode, return nil. Do not hash an empty string. That hash starts with 38b060a7

</details>
<details>
<summary>an instance that is not a script has no hash</summary>

**Expected:** a Folder gives an error or nil

**How to fix:** Check the class before you read the bytecode field. In another class the same offset holds unrelated memory

</details>
<details>
<summary>rejects values that are not instances</summary>

**Expected:** nil and a number raise an error

**How to fix:** Check that argument 1 is an Instance before you read its pointer. Without this check the client can crash

</details>
<!-- checks:end -->

## See also

- [`getscriptbytecode`](getscriptbytecode.md): the bytes behind the hash
- [`getfunctionhash`](../Closures/getfunctionhash.md): the hash of one function
- [`crypt.hash`](../Crypt/crypt.hash.md): hashes any text
