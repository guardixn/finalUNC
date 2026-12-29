# getscriptbytecode

Returns the compiled bytecode of a script as a binary string. Decompilers and code searches use it, and the script does not need to run.

**Standard** | Scripts

## Syntax

```luau
getscriptbytecode(Script: BaseScript | ModuleScript): string?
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
| The argument is an instance that is not a script | `nil` or an error |
| The argument is not an instance | An error |

## Example

```luau
local Animate = game:GetService("Players").LocalPlayer.Character.Animate
local Bytecode = getscriptbytecode(Animate)

print(type(Bytecode), #Bytecode > 0) -- string true
print(Bytecode == getscriptbytecode(Animate:Clone())) -- true
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns the bytecode of a module | Core | a ModuleScript that nobody required gives a string of at least 32 bytes that is not source text | Read the protected string of the ModuleScript and push it with its size. Do not wait until the module runs, because the engine has the bytecode before that. Do not return the text from decompile |
| returns the bytecode of a LocalScript | Core | a LocalScript with code gives a string of at least 32 bytes | The bytecode field has another offset in LocalScript than in ModuleScript. Select the offset by the class of the script |
| gives the same bytes again | Core | two calls on one script give equal strings | Do not change the stored bytecode when you unwrap it, and do not add data that changes, such as a key or a time |
| different code gives different bytes | Core | two modules with different code give different strings | Read the bytecode from the script in argument 1. Do not return a constant or the result of an earlier call |
| has the texts of the code | Core | copies of the default LocalScripts, all without a parent and with random names, give bytecode with the text that only their own code has. In the finalUNC lobby these are ten modules, whose words are in an order that only the server knows. The check also unpacks the wrapped form that Roblox sends | Return the bytes that the engine stores for this script. Do not make new bytecode from the value of the module, because that has the fields but not the code |
| keeps zero bytes | Core | Luau bytecode has zero bytes after its string table, and the result contains them | Push the result with lua_pushlstring and the full size. lua_pushstring stops at the first zero byte |
| depends only on the code | Core | copies of the default LocalScripts, all without a parent and with the same name: two copies of one script give the same bytes, and copies of different scripts give different ones. In the finalUNC lobby these are modules that differ only in a text of an inner function | Return the bytes that the engine stores for each script and nothing else. Do not add the name, the path or the pointer of the instance |
| shows a small change of the code | Strict | two game modules with the same source give equal strings, and one with another number gives another string | Return all bytes of the script. The number is stored after the string table, so a string that ends at the first zero byte is the same for all three modules |
| a LocalScript without code gives no bytecode | Strict | a new LocalScript gives nil. An error is also accepted | If the script has no bytecode, or its size is 0, return nil. Do not return an empty string and do not compile an empty source |
| a ModuleScript without code gives no bytecode | Strict | a new ModuleScript gives nil. An error is also accepted | ModuleScript needs its own check, because its bytecode is in another field. Return nil when the size is 0 |
| a server script gives no bytecode | Strict | a Script that only the server runs gives nil. An error is also accepted | Roblox sends such a script without its code. Check the size of the bytecode and return nil when it is 0 |
| does not run the script | Strict | a module is not loaded after the call | Read the stored bytecode. Do not call require to make the engine load the module |
| an instance that is not a script gives no bytecode | Strict | a Folder gives an error or nil | Check the class before you read the bytecode field. In another class the same offset holds unrelated memory |
| rejects values that are not instances | Strict | nil and a number raise an error | Check that argument 1 is an Instance before you read its pointer. Without this check the client can crash |
<!-- checks:end -->

## See also

- [`getscripthash`](getscripthash.md): a short value to compare two scripts
- [`getscriptclosure`](getscriptclosure.md): loads the bytecode as a function
- [`decompile`](decompile.md): turns it into source
- [`disassemble`](disassemble.md): shows the instructions of one function
