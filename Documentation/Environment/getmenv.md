# getmenv

Returns the global table of one loaded ModuleScript. It is `getsenv` for modules only, so a script gets an error for a wrong object and not a wrong table.

**Optional** | [Environment](../README.md#environment)

## Syntax

```luau
getmenv(Module: ModuleScript): {[any]: any}?
```

## Example

```luau
local LocalPlayer = game:GetService("Players").LocalPlayer
local Module = LocalPlayer.PlayerScripts:WaitForChild("PlayerModule")
local Environment = getmenv(Module)

print(Environment.script == Module) --> true
print(Environment == getsenv(Module)) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Module` | ModuleScript | A module that a script already required. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Environment` | {[any]: any}? | The live globals of the module. The field `script` is the module. Some executors give `nil` for a module that is not loaded. |

## Behavior

- The result is the table that `getfenv` gives for a Luau function of the module, and the one that `getsenv(Module)` gives.
- All functions of the module see a write.
- The call never loads the module.

## Errors

| When | What happens |
| --- | --- |
| The module is not loaded | An error, or `nil` in some executors. |
| The value is not a ModuleScript | Real raises an error. In Lynx and Madium `getmenv` is a second name of `getsenv`, so it also works for a LocalScript. |

## How to build it

1. Check that the argument is a ModuleScript.
2. Find a closure whose `env` has a raw `script` field that is the module, or use the thread that the engine keeps for it.
3. Push that table, or raise an error.

**Common mistakes**

- Looking only at running threads. The thread of a module ends when the module returns.
- `require` to get an environment. That runs game code.
- A search that is different from the one in `getsenv`. The two functions then give different tables.

## What finalUNC checks

The result must be the table that a function of the module really uses. The checks need a ModuleScript that the game already loaded and that returned a Luau function or a table with one. Without it they are skipped, because an error or `nil` then proves nothing. finalUNC also asks for a copy of a module that nobody loaded. If the function calls `require`, it gives a table there, and the check fails.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getmenv"}}
```

**Core checks (2)**

<details>
<summary>gives the environment of a loaded module</summary>

**Expected:** the result is the environment of the functions of the module, and its script global is the module. In the finalUNC lobby it has a global that the code of the module set

**How to fix:** Return the env field of the closures of the module, or the gt field of the thread that ran it. Do not build a new table and do not return the globals of the caller

</details>
<details>
<summary>gives nothing for a module that was never required</summary>

**Expected:** a new ModuleScript and a copy of a game module have no environment, so the call raises an error or returns nil. The code of the module does not run

**How to fix:** Only look for an existing environment. Do not require the module to get one, and do not make a table for a module that did not run

</details>

**Edge cases (3)**

<details>
<summary>gives each module its own environment</summary>

**Expected:** two modules give two tables, and each table has its own script global

**How to fix:** Use the Instance pointer of the module as the key of the search. A cached last result or the first module that is found gives the wrong table

</details>
<details>
<summary>agrees with getsenv</summary>

**Expected:** getsenv gives the same table for the same module

**How to fix:** Let both functions use the same search. A module has exactly one environment

</details>
<details>
<summary>runs no foreign code while it searches</summary>

**Expected:** the search does not call metamethods of environments that it passes

**How to fix:** Read the script field of each candidate with lua\_rawgetfield, and compare it only if it is an Instance. lua\_getfield calls the \_\_index function of a custom environment

</details>
<!-- checks:end -->

## See also

- [`getsenv`](getsenv.md): works for all scripts
- [`getloadedmodules`](../Scripts/getloadedmodules.md): lists the modules that are loaded
- Real docs: <https://docs.projectreal.gg/en/reference/scripts/getmenv>
