# disassemble

Lists the bytecode instructions of a Luau function as text. It shows what a function really does when a decompiler is not exact enough.

**Optional** | [Scripts](../README.md#scripts)

## Syntax

```luau
disassemble(Function: (...any) -> ...any, Options: any?): string
```

## Example

```luau
local Listing = disassemble(function()
    return "frostbite"
end)

print(string.find(Listing, "frostbite", 1, true) ~= nil) -- true
print(pcall(disassemble, math.max) == false) -- true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Function` | `(...any) -> ...any` | A Luau function. Wave reads a bytecode string instead, for example from `getfunctionbytecode`. Kawaii takes a function, a bytecode string or a script |
| `Options` | `any?` | Real reads `Recursive`, `ShowLines`, `ShowConstants` and `StringPreviewMax` from a table |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Listing` | `string` | The instructions as text |

## Behavior

- The text contains the constants of the function, such as its strings.
- Different instructions give different texts.
- The call does not run the function.
- No source defines the format, so do not parse the text.

## Errors

| When | What happens |
| --- | --- |
| `Function` is a C function | An error, because it has no bytecode |

## How to build it

1. Refuse a C function with an error.
2. Walk `Proto.code`. If the client stores the opcodes in an encoded form, decode them first.
3. Print one line for each instruction with its name, its registers and the constant that it uses. Skip the AUX word of the instructions that have one.
4. Go on with the inner functions in `Proto.p`.

> [!TIP]
> `luau-compile --text` prints the same information for a source file. Compare its output with yours to find a wrong opcode length.

- The VM writes cache slots into some instructions while a function runs, for example in GETTABLEKS and NAMECALL. Leave these bytes out, or two listings of one function differ.

## What finalUNC checks

In the finalUNC lobby, ten game functions differ only in one word, and only the server knows their order. The words must be in the text. In other games, only one function of the default module `BaseOcclusion` may show a certain warning. finalUNC tries the function first. If this raises an error, it tries the bytecode from `getfunctionbytecode`, so both forms pass.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"disassemble"}}
```

**Core checks (3)**

<details>
<summary>shows the constants of the function</summary>

**Expected:** of the functions of the default module BaseOcclusion, only GetOcclusionMode gives a text with its warning. In the finalUNC lobby these are ten functions, whose words are in an order that only the server knows

**How to fix:** Decode the constant table of the Proto and print the value next to each LOADK instruction. If the text is empty, the decoder stopped at an opcode that it does not know

</details>
<details>
<summary>does not run the function</summary>

**Expected:** a function that counts its calls has zero calls after disassemble

**How to fix:** Read the Proto of the closure. Do not call the function to see what it does

</details>
<details>
<summary>shows the instructions of the function</summary>

**Expected:** a function that adds and one that subtracts give different texts, although their constants are equal

**How to fix:** Print the name of each opcode, not only the constants. Decode the opcodes first if the client stores them in an encoded form

</details>

**Edge cases (1)**

<details>
<summary>refuses a C function</summary>

**Expected:** print has no bytecode, so the call raises an error

**How to fix:** Check isC of the closure before you read its Proto. In a C closure the same place holds a function pointer, and to read it as a Proto crashes the client

</details>
<!-- checks:end -->

## See also

- [`getfunctionbytecode`](../Closures/getfunctionbytecode.md): gives the bytes
- [`decompile`](decompile.md): gives source text
- [`debug.getconstants`](../Debug/debug.getconstants.md): only the constants
- [`debug.getprotos`](../Debug/debug.getprotos.md): gives the inner functions
