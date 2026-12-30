# Raw bytecode is refused

`loadstring` must accept only source code. Bytecode that did not come from the compiler of the executor must not reach the Luau VM.

**Security** | [Security](../README.md#security) | no global function, counted in the Security score

## What this protects

The memory of the Roblox process, and with it your PC. The Luau VM trusts bytecode and does not check indexes, jumps or types again. The Luau documentation names this as the reason to keep bytecode away from `loadstring`.

## Behavior

- `loadstring` returns nil and a message, or raises an error, for real bytecode.
- finalUNC takes the bytecode from `getscriptbytecode` and `getfunctionbytecode`. It does not change the bytecode and never calls a function that comes back.
- `loadstring("return 1")` must work first. If it does not, the checks are skipped.

> [!NOTE]
> Some executors return bytecode in their own encoding. These checks then pass, although the form of the VM could still load.

## How to build it

1. Send each string through `Luau::compile` and give only that result to `luau_load`.
2. Use one function for this in `loadstring`, `loadfile` and `dofile`.

Common mistakes:

- A branch that looks at the first byte and loads the text directly if it looks like bytecode. This branch is the hole.
- A filter for the first byte without the compiler behind it. Bytecode starts with its version number. Versions 9, 10 and 13 are the same bytes as a tab, a line feed and a carriage return, and the experimental version 100 is the letter d.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"Raw bytecode is refused"}}
```

**Core checks (2)**

<details>
<summary>bytecode of a LocalScript does not load</summary>

**Expected:** loadstring accepts only source code, so real bytecode gives nil and a message, or an error

**How to fix:** Send each string through Luau::compile and give only that result to luau\_load. The Luau VM does not check bytecode, so a changed bytecode string can read and write memory outside the sandbox

</details>
<details>
<summary>bytecode of a ModuleScript does not load</summary>

**Expected:** loadstring accepts only source code, so real bytecode gives nil and a message, or an error

**How to fix:** Send each string through Luau::compile and give only that result to luau\_load. The Luau VM does not check bytecode, so a changed bytecode string can read and write memory outside the sandbox

</details>

**Edge cases (1)**

<details>
<summary>bytecode of a function does not load</summary>

**Expected:** loadstring gives no function for the result of getfunctionbytecode

**How to fix:** Send this string through Luau::compile too. Do not depend on a filter for the first byte: it is the version of the bytecode, and the versions 9, 10 and 13 look like a tab, a line feed and a carriage return

</details>
<!-- checks:end -->

## See also

- [loadstring](../Closures/loadstring.md): compiles source code
- [File loaders refuse bytecode](../Vulnerabilities/File-loaders-refuse-bytecode.md): the same rule for files
- [getscriptbytecode](../Scripts/getscriptbytecode.md): reads the bytecode of a script
