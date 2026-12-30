# getsenv

Returns the global table of one running script. You can read and change the globals that a game script made, and call its global functions.

**Standard** | [Environment](../README.md#environment)

## Syntax

```luau
getsenv(Script: LocalScript | ModuleScript | Script): {[any]: any}?
```

## Example

```luau
local LocalPlayer = game:GetService("Players").LocalPlayer
local Animate = LocalPlayer.Character:WaitForChild("Animate")
local Environment = getsenv(Animate)

print(Environment.script == Animate) --> true
print(Environment.game == game) --> true
print(Environment.getgenv) --> nil
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Script` | LocalScript, ModuleScript or Script | The script. A `Script` works only if its `RunContext` is `Client`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Environment` | {[any]: any}? | The live globals of the script. The field `script` is the script itself. The table below says when it is `nil`. |

## Behavior

- The table is live. The script sees each write, and so does the next call of `getsenv`.
- Only globals are in it. For local variables, use `debug.getupvalue` and `debug.getstack`.
- It inherits from `getrenv()`, so it has `game` but not `getgenv`.
- The result for a script that stopped is not defined.

| State of the script | Result |
| --- | --- |
| A running LocalScript | Its environment |
| A loaded ModuleScript | The environment that its functions use |
| A script that never ran, or a module that nothing required | An error (sUNC), or `nil` in some executors |
| A script inside an Actor | `nil` (sUNC), or an error in some executors |

## Errors

| When | What happens |
| --- | --- |
| The script does not run | sUNC raises an error. Some executors return `nil`. |
| The value is not a script | An error or `nil`, never a table. |

## How to build it

1. Check that the argument is a script.
2. For a LocalScript, find the `lua_State` that runs it and push its `gt`. The engine keeps a reference to that thread while the script is enabled.
3. For a ModuleScript, that thread already ended. Find a closure whose `env` has a raw `script` field that is the module, or use the thread that the engine keeps for a loaded module.
4. Compare `Thread->global` with `L->global`. If they differ, push `nil`.
5. Call `lua_setsafeenv(L, -1, false)` on the result, as `getfenv` does. If not, the script keeps values that it resolved when it loaded.
6. Raise an error if you found nothing.

**Common mistakes**

- Comparing names. Two scripts can have the same name, so compare the Instance pointer.
- `lua_getfield` during a heap search. It calls the `__index` of tables that belong to other scripts, and an error there stops the search. Use `lua_rawgetfield`.
- A new table with only a `script` field. It looks correct, but it has no connection to the script.
- A table from the Luau state of an Actor. Two garbage collectors then work on one object and damage it.

## What finalUNC checks

In the finalUNC lobby, one check reads a global of the game script `Vault`. Its text is new for each player, and only this script and the server know it. In other games they use the default `Animate` script or another LocalScript of the player, and a module that the game already loaded. The checks for "no environment" are skipped if `getsenv` gives no environment for any script.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getsenv"}}
```

**Core checks (4)**

<details>
<summary>gives the environment of a running script</summary>

**Expected:** the result is a table, and its script global is the script that was passed

**How to fix:** Find the Luau thread that runs the script and return its gt table. Compare the Instance pointer and not the name, and do not return the environment of the caller

</details>
<details>
<summary>has the globals that the script made</summary>

**Expected:** in the finalUNC lobby, the global TestbedSecret of the script Vault has the text that only this script and the server know

**How to fix:** Return the table that the code of the script writes to. A new table with only a script field, or the game globals that it inherits from, does not have this global

</details>
<details>
<summary>gives the same live table each time</summary>

**Expected:** two calls return the same table, and a value that is written to the first is in the second

**How to fix:** Push the existing gt or env table of the script. Do not build a new table and do not copy the globals

</details>
<details>
<summary>gives the environment of module functions</summary>

**Expected:** for a loaded ModuleScript the result is the environment of the functions of the module. In the finalUNC lobby it has a global that the code of the module set

**How to fix:** The thread of a module ends when the module returns, so a search in the running threads does not find it. Use the env field of the closures of the module

</details>

**Edge cases (8)**

<details>
<summary>inherits from the game and not from the executor</summary>

**Expected:** the environment has the global game, and it does not have getgenv or hookfunction

**How to fix:** Return the table of the script itself, which has \_\_index = the game globals. If executor functions are in it, they are registered in the globals of the game or the result is an executor table

</details>
<details>
<summary>gives the environment of a running script without a parent</summary>

**Expected:** a LocalScript that lost its parent while its thread waits still gives its environment

**How to fix:** Find the thread that belongs to the script, and do not ask if the script is in the game. A script keeps running after its parent becomes nil

</details>
<details>
<summary>does not need the script global</summary>

**Expected:** a running script gives its environment while its script global is nil

**How to fix:** Compare the script reference that the engine keeps for each thread. The global script is a normal value that game code can change

</details>
<details>
<summary>gives nothing for a script that never ran</summary>

**Expected:** a new LocalScript has no environment, so the call raises an error or returns nil

**How to fix:** Raise an error (or return nil) if no thread or closure belongs to the script. Do not make a table with only a script field, and do not return the globals of the game

</details>
<details>
<summary>gives nothing for a module that was never required</summary>

**Expected:** a new ModuleScript and a copy of a game module have no environment, so the call raises an error or returns nil. The code of the module does not run

**How to fix:** Only look for an existing environment. Do not require the module and do not make a table for it

</details>
<details>
<summary>gives nothing for an Instance that is not a script</summary>

**Expected:** a Folder has no environment, so the call raises an error or returns nil

**How to fix:** Check the class of the Instance before you read script fields. A Folder has other data at the offsets of a script, so a missing check can also crash

</details>
<details>
<summary>gives no table from the Luau state of an Actor</summary>

**Expected:** for a script inside an Actor the call returns nil or raises an error

**How to fix:** Compare the global field of the script thread with the global field of the calling thread. If they differ, push nil. A table from another Luau state must not get into this one, because the two garbage collectors then damage each other

</details>
<details>
<summary>runs no foreign code while it searches</summary>

**Expected:** the search does not call metamethods of environments that it passes

**How to fix:** Read the script field of each candidate with lua\_rawgetfield, and compare it only if it is an Instance. lua\_getfield calls the \_\_index function of a custom environment, and an error in it stops the search

</details>
<!-- checks:end -->

## See also

- [`getmenv`](getmenv.md): only for modules
- [`gettenv`](gettenv.md): the globals of a thread
- [`getscriptthread`](../Scripts/getscriptthread.md): finds the thread of a script
- sUNC: <https://docs.sunc.io/Scripts/getsenv/>
- Volt docs: <https://volt.rs/docs/scripts/getsenv>
