# getscriptbytecode

Returns the compiled bytecode of a script as a binary string. Decompilers and code searches use it, and the script does not need to run.

**Standard** | [Scripts](../README.md#scripts)

## Syntax

```luau
getscriptbytecode(Script: BaseScript | ModuleScript): string?
```

## Example

```luau
local Animate = game:GetService("Players").LocalPlayer.Character.Animate
local Bytecode = getscriptbytecode(Animate)

print(type(Bytecode), #Bytecode > 0) -- string true
print(Bytecode == getscriptbytecode(Animate:Clone())) -- true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Script` | `BaseScript \| ModuleScript` | The script to read |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Bytecode` | `string?` | The bytecode, which can contain zero bytes. It is `nil` if the script has no code |

## Behavior

- Equal code gives equal bytes. The name, the parent and the state of the script do not matter.
- The call does not run the script.
- Most executors return plain Luau bytecode. The first byte is then the version, and the texts of the script are readable. Some return the compressed form that Roblox sends. finalUNC accepts both.
- A server `Script` has no bytecode on the client.
- UNC lists `dumpstring` as a second name. finalUNC does not look for it, because the `dumpstring` of Synapse X compiles a text and takes no script.

## Errors

| When | What happens |
| --- | --- |
| The script has no code | sUNC: the result is `nil`. Some executors raise an error. An empty string is wrong |
| The bytecode is still in the wrapped form of Roblox (it starts with other bytes than a version) | Not allowed. Unwrap it first |
| The argument is an instance that is not a script | `nil` or an error |
| The argument is not an instance | An error |

## How to build it

1. Check that argument 1 is an instance of a script class.
2. Read the protected string of the script. `LocalScript` and `ModuleScript` keep it at different offsets.
3. If the size is 0, return `nil`.
4. Unwrap the data without a change to the stored copy, and push it with `lua_pushlstring` and the real size.

> [!WARNING]
> `lua_pushstring` stops at the first zero byte. Plain bytecode has one right after its string table, so the result looks good but has no code in it.

- If the first byte of your plain bytecode is 0, the rest is the text of a compile error. Then the unwrap step is wrong.
- Do not compile an empty source for a script without code. The caller cannot tell it from a real script.

## What finalUNC checks

In the finalUNC lobby, ten modules differ only in one word of an inner function, and only the server knows their order. The words must be in the bytecode. In other games, finalUNC clones the default scripts `PlayerScriptsLoader` and `RbxCharacterSounds`, gives the clones random names, and looks for the text that only the code of each one has. finalUNC unpacks the compressed form of Roblox before it looks.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getscriptbytecode"}}
```

**Core checks (7)**

<details>
<summary>returns the bytecode of a module</summary>

**Expected:** a ModuleScript that nobody required gives a string of at least 32 bytes that is not source text

**How to fix:** Read the protected string of the ModuleScript and push it with its size. Do not wait until the module runs, because the engine has the bytecode before that. Do not return the text from decompile

</details>
<details>
<summary>returns the bytecode of a LocalScript</summary>

**Expected:** a LocalScript with code gives a string of at least 32 bytes

**How to fix:** The bytecode field has another offset in LocalScript than in ModuleScript. Select the offset by the class of the script

</details>
<details>
<summary>gives the same bytes again</summary>

**Expected:** two calls on one script give equal strings

**How to fix:** Do not change the stored bytecode when you unwrap it, and do not add data that changes, such as a key or a time

</details>
<details>
<summary>different code gives different bytes</summary>

**Expected:** two modules with different code give different strings

**How to fix:** Read the bytecode from the script in argument 1. Do not return a constant or the result of an earlier call

</details>
<details>
<summary>has the texts of the code</summary>

**Expected:** copies of the default LocalScripts, all without a parent and with random names, give bytecode with the text that only their own code has. In the finalUNC lobby these are ten modules, whose words are in an order that only the server knows. The check also unpacks the wrapped form that Roblox sends

**How to fix:** Return the bytes that the engine stores for this script. Do not make new bytecode from the value of the module, because that has the fields but not the code

</details>
<details>
<summary>keeps zero bytes</summary>

**Expected:** Luau bytecode has zero bytes after its string table, and the result contains them

**How to fix:** Push the result with lua\_pushlstring and the full size. lua\_pushstring stops at the first zero byte

</details>
<details>
<summary>depends only on the code</summary>

**Expected:** copies of the default LocalScripts, all without a parent and with the same name: two copies of one script give the same bytes, and copies of different scripts give different ones. In the finalUNC lobby these are modules that differ only in a text of an inner function

**How to fix:** Return the bytes that the engine stores for each script and nothing else. Do not add the name, the path or the pointer of the instance

</details>

**Edge cases (9)**

<details>
<summary>accepts a Script that runs on the client</summary>

**Expected:** in the finalUNC lobby, a Script with the RunContext Client gives a bytecode

**How to fix:** Do not refuse the class Script. With the RunContext Client it is on the client with its bytecode, and many games use it in place of a LocalScript

</details>
<details>
<summary>is plain Luau bytecode</summary>

**Expected:** the first byte is a version of Luau bytecode (3 to 31), and not the wrapped form that Roblox sends

**How to fix:** Roblox compresses bytecode with Zstandard and mixes it with a hash (RSB1). Undo both steps before you return it, because each decompiler expects the plain form

</details>
<details>
<summary>shows a small change of the code</summary>

**Expected:** two game modules with the same source give equal strings, and one with another number gives another string

**How to fix:** Return all bytes of the script. The number is stored after the string table, so a string that ends at the first zero byte is the same for all three modules

</details>
<details>
<summary>a LocalScript without code gives no bytecode</summary>

**Expected:** a new LocalScript gives nil. An error is also accepted

**How to fix:** If the script has no bytecode, or its size is 0, return nil. Do not return an empty string and do not compile an empty source

</details>
<details>
<summary>a ModuleScript without code gives no bytecode</summary>

**Expected:** a new ModuleScript gives nil. An error is also accepted

**How to fix:** ModuleScript needs its own check, because its bytecode is in another field. Return nil when the size is 0

</details>
<details>
<summary>a server script gives no bytecode</summary>

**Expected:** a Script that only the server runs gives nil. An error is also accepted

**How to fix:** Roblox sends such a script without its code. Check the size of the bytecode and return nil when it is 0

</details>
<details>
<summary>does not run the script</summary>

**Expected:** a module is not loaded after the call

**How to fix:** Read the stored bytecode. Do not call require to make the engine load the module

</details>
<details>
<summary>an instance that is not a script gives no bytecode</summary>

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

- [`getscripthash`](getscripthash.md): a short value to compare two scripts
- [`getscriptclosure`](getscriptclosure.md): loads the bytecode as a function
- [`decompile`](decompile.md): turns it into source
- [`disassemble`](disassemble.md): shows the instructions of one function
