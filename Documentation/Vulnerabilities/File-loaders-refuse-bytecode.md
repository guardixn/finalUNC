# File loaders refuse bytecode

Luau code must go through the compiler before the VM runs it. This page is about `loadstring`, `loadfile` and `dofile`, which must not skip the compiler.

**Security** | [Vulnerabilities](../README.md#vulnerabilities) | no global function, counted in the Security score

## What this protects

The memory of the Roblox process, and with it your PC. The sandbox of Luau is safe only for bytecode from the compiler of the executor.

## Behavior

- The three functions treat each text as source code.
- finalUNC sends a zero byte with a random text after it. For the VM, such a text is only an error message without instructions, so the test is safe on each executor. If the random text comes back as the full error, the text went to the VM directly.
- One more check writes the bytecode of a small finalUNC function to a workspace file and loads it with `loadfile`. It never calls the result.

> [!NOTE]
> If the executor encodes bytecode in its own way, a pass is not full proof.

## How to build it

1. Put `Luau::compile` and `luau_load` in one function that takes only source code.
2. Use it for each loader.
3. If you store compiled code on the disk for speed, keep it outside the workspace and sign it.

A test of the first byte does not replace the compiler.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"File loaders refuse bytecode"}}
```

**Core checks (2)**

<details>
<summary>loadstring compiles each text</summary>

**Expected:** loadstring treats a text that starts with a zero byte as source code and not as bytecode

**How to fix:** Always send the text through Luau::compile and give only that result to luau\_load. This text went to luau\_load without the compiler. The VM trusts bytecode and does not check it, so only your own call of the compiler may make it

</details>
<details>
<summary>loadfile compiles each file</summary>

**Expected:** loadfile treats a file that starts with a zero byte as source code and not as bytecode

**How to fix:** Always send the text through Luau::compile and give only that result to luau\_load. This text went to luau\_load without the compiler. The VM trusts bytecode and does not check it, so only your own call of the compiler may make it. loadfile and loadstring must share one function for this

</details>

**Edge cases (2)**

<details>
<summary>dofile compiles each file</summary>

**Expected:** dofile treats a file that starts with a zero byte as source code and not as bytecode

**How to fix:** Always send the text through Luau::compile and give only that result to luau\_load. This text went to luau\_load without the compiler. The VM trusts bytecode and does not check it, so only your own call of the compiler may make it. dofile and loadstring must share one function for this

</details>
<details>
<summary>loadfile refuses the bytecode of a function</summary>

**Expected:** loadfile gives nil or an error for a file with the result of getfunctionbytecode

**How to fix:** Send each file through Luau::compile, also a file that looks like bytecode. The compiler then gives a syntax error for it. Remove each branch that looks at the first bytes and calls luau\_load directly

</details>
<!-- checks:end -->

## See also

- [Raw bytecode is refused](../Security/Raw-bytecode-is-refused.md): the bytecode of game scripts
- [loadfile](../Filesystem/loadfile.md): loads a file
- [dofile](../Filesystem/dofile.md): runs a file
