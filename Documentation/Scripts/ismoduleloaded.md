# ismoduleloaded

Says if a `ModuleScript` already ran through `require`. Ask before you call `require`, so you do not run a module that the game has not started yet.

**Optional** | [Scripts](../README.md#scripts)

## Syntax

```luau
ismoduleloaded(Module: ModuleScript): boolean
```

## Example

```luau
local Module = game:GetService("ReplicatedStorage"):FindFirstChildWhichIsA("ModuleScript", true):Clone()

print(ismoduleloaded(Module)) -- false
require(Module)
print(ismoduleloaded(Module)) -- true
```

The example needs a module in `ReplicatedStorage` that does not use `script.Parent`, because the copy has no parent.

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Module` | `ModuleScript` | The module to look at |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsLoaded` | `boolean` | `true` if the module ran and returned its value |

## Behavior

- The result is `false` before `require` and `true` after it.
- It does not matter who called `require`. A module of the game is loaded too.
- Two copies of one module have separate states.
- A module whose code raised an error is not loaded. sUNC says this for `getloadedmodules`.
- The result is `true` for each module in the list of `getloadedmodules`.

## Errors

| When | What happens |
| --- | --- |
| `Module` is an instance of another class | `false` or an error. It depends on the executor |

## How to build it

Share the code with `getloadedmodules`: look up the entry of the module in the global state of the caller and compare its state with the value for "finished".

> [!NOTE]
> Only Wave documents this function, with one sentence. finalUNC checks only what follows directly from it.

- Push `false` for a module without an entry. `nil` is not `false` for a script that compares.
- Look up the instance, not its name or its bytecode. A clone has both in common with its source.

## What finalUNC checks

For one check, a game script requires a new copy of a module. Another check loads a copy of a default control module without its parent, so the console shows one error from this copy.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"ismoduleloaded"}}
```

**Core checks (2)**

<details>
<summary>the result follows require</summary>

**Expected:** exactly false before require and exactly true after it

**How to fix:** Read the load state that the engine keeps for the ModuleScript, and push it with lua\_pushboolean. If your require does not use the engine module cache, fix that first

</details>
<details>
<summary>the result follows a require of the game</summary>

**Expected:** exactly false before a game script requires a new module and exactly true after it

**How to fix:** Read the load state in the Luau state of the game. A list of the require calls of the executor does not have this module

</details>

**Edge cases (5)**

<details>
<summary>a module that raised an error is not loaded</summary>

**Expected:** a module whose code stopped with an error gives false

**How to fix:** The engine has two states for a module that ended: with a value and with an error. Return true only for the first one

</details>
<details>
<summary>tells two copies apart</summary>

**Expected:** if two modules have the same code and only one was required, the other one gives false

**How to fix:** Look up the instance itself. Do not compare names, bytecode or hashes

</details>
<details>
<summary>knows modules that the game loaded</summary>

**Expected:** a module that a game script required gives true, although the executor never required it

**How to fix:** Do not keep a list of the require calls of the executor. Read the load state in the Luau state of the game

</details>
<details>
<summary>agrees with getloadedmodules</summary>

**Expected:** each of the first 50 modules in the list of getloadedmodules gives true

**How to fix:** Use one function for both. getloadedmodules is the list of the modules for which ismoduleloaded gives true

</details>
<details>
<summary>a script that is not a module is not loaded</summary>

**Expected:** a LocalScript gives false or an error

**How to fix:** Check the class before you read the load state. In a LocalScript the same offset holds other data

</details>
<!-- checks:end -->

## See also

- [`getloadedmodules`](getloadedmodules.md): lists all loaded modules
- [`getmodules`](getmodules.md): lists all modules
- [`require`](require.md): loads the module
