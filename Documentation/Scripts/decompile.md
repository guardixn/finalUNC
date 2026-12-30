# decompile

Rebuilds readable Luau source from the bytecode of a script. It is the usual way to read what a script of the game does.

**Extended** | [Scripts](../README.md#scripts)

## Syntax

```luau
decompile(Script: LuaSourceContainer): string
```

## Example

```luau
local Animate = game:GetService("Players").LocalPlayer.Character.Animate
local Source = decompile(Animate)

print(type(Source)) -- string
print(string.find(Source, "Humanoid", 1, true) ~= nil) -- true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Script` | `LuaSourceContainer` | The script to read. Some executors also accept a bytecode string or a function |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Source` | `string` | Luau source text |

## Behavior

- The text is not the original. Comments are lost, and local variables get new names.
- Field names, texts and numbers are in the bytecode, so they are in the source too.
- The call can wait while a worker thread or a web service does the work.
- Two calls for one script can choose different variable names.
- Volt takes a `DecompilerOptions` object as argument 2. Kawaii takes a table with `target` and `mode`.

## Errors

| When | What happens |
| --- | --- |
| The script has no code | An error, `nil` or a text with a message. It depends on the executor |
| The decompiler fails | Most executors raise an error |

## How to build it

1. Read the bytecode as in `getscriptbytecode`.
2. Decode the string table, the constants and then each function with its parameters, upvalues and inner functions.
3. Do this outside of the game thread. Yield the calling Luau thread, and resume it on the scheduler with the text.

> [!WARNING]
> Newer bytecode stores table constants together with their values. A decoder that knows only the older form with keys loses every number and text of such a table.

- Write numbers with full precision. `0.1` that becomes `0.10000000149` changes what the script does.
- If you cache results, use a hash of the complete bytecode as the key. Two versions of a script can have the same name and the same size.
- Raise an error if the work fails. A text such as "not supported" looks like source to a script.
- If you use a web service, tell the user, because the bytecode leaves the computer.

## What finalUNC checks

In the finalUNC lobby, ten modules differ only in one word of an inner function, and only the server knows their order. The words must be in the source. The source of another module must compile, and its values and functions must do the same as before. In other games, finalUNC clones the default scripts `PlayerScriptsLoader` and `RbxCharacterSounds`, gives the clones random names, and looks for the text that only the code of each one has.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"decompile"}}
```

**Core checks (4)**

<details>
<summary>returns source text</summary>

**Expected:** a module gives a string that is not empty and has no zero bytes

**How to fix:** Return source text. A zero byte means that the result is bytecode or that a buffer has the wrong length

</details>
<details>
<summary>keeps names and texts</summary>

**Expected:** each field name and each text of the table that the module returns is in the source

**How to fix:** Decode the string table and the table constants of the bytecode. If the text is an error message, look at the bytecode version and at the service that you use

</details>
<details>
<summary>shows a text that only the code has</summary>

**Expected:** copies of the default LocalScripts, all without a parent and with random names, give the text that only their own code has. In the finalUNC lobby these are ten modules, whose words are in an order that only the server knows

**How to fix:** Decode the constants of the main function and of each inner function. A text that you write from the result of require, or from the name of the script, has nothing from the code

</details>
<details>
<summary>different modules give different text</summary>

**Expected:** two modules with different code do not give the same text

**How to fix:** Decompile the script from argument 1. A fixed text, such as a message that says not supported, is not a result

</details>

**Edge cases (5)**

<details>
<summary>accepts a Script that runs on the client</summary>

**Expected:** in the finalUNC lobby, a Script with the RunContext Client gives source text

**How to fix:** Do not refuse the class Script. With the RunContext Client it is on the client with its bytecode, and many games use it in place of a LocalScript

</details>
<details>
<summary>the text does the same as the module</summary>

**Expected:** the text compiles, and it returns the same table as the module, with each number, text and boolean

**How to fix:** Write number constants with full precision, and decode table constants that have values. The compile error or the field name shows what is wrong

</details>
<details>
<summary>functions in the text do the same as in the module</summary>

**Expected:** the functions of a module give the same results when they come from the text, with upvalues, extra arguments and inner functions

**How to fix:** Rebuild each Proto with its parameters, its upvalues and its varargs. The message names the function that differs. CAPTURE instructions after NEWCLOSURE say which local or upvalue an inner function uses

</details>
<details>
<summary>shows a small change of the code</summary>

**Expected:** two modules that differ in one number give texts with 1200 and with 1201

**How to fix:** If you cache results, use a hash of the complete bytecode as the key. The name of the script or the size of the bytecode is the same for both modules

</details>
<details>
<summary>does not stop the game</summary>

**Expected:** if the call needs more than one second, other threads get frames during that time

**How to fix:** Do the work on another thread and yield the Luau thread that called. Resume it on the game thread when the text is ready

</details>
<!-- checks:end -->

## See also

- [`DecompilerOptions.new`](DecompilerOptions.new.md): changes how the source looks
- [`disassemble`](disassemble.md): shows the instructions, when the source is not exact enough
- [`getscriptbytecode`](getscriptbytecode.md): the input of the decompiler
- [`saveinstance`](saveinstance.md): stores the source of many scripts in one file
