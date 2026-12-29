# require

Runs a `ModuleScript` once and returns its value. Roblox has this global too, but in an executor it must also accept the modules of the game.

**Extended** | Scripts

## Syntax

```luau
require(Module: ModuleScript): any
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Module` | `ModuleScript` | The module to load |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Value` | `any` | The value that the module returned. Each later call gives the same one |

## Behavior

- The first call runs the module, and later calls return the stored value.
- The game and the executor share the value. If you change a field of the table, the game sees it.
- A clone is another module with its own value.
- The call waits until the module returns.
- The identity of the calling thread is the same before and after the call.
- finalUNC does not check asset IDs, string paths and modules without code, because no source defines them for executor code.

## Errors

| When | What happens |
| --- | --- |
| The argument is not a `ModuleScript` | An error |
| The code of the module raises an error | An error |

## Example

```luau
local Module = game:GetService("ReplicatedStorage"):FindFirstChildWhichIsA("ModuleScript", true)

print(require(Module) == require(Module)) -- true
```

## Notes for executor developers

1. Save the identity of the thread and set it to 2.
2. Call the `require` of the engine. It has the cache that the game uses.
3. Restore the identity on each exit: after the result, after an error and after a yield.

> [!WARNING]
> Without step 1 the engine refuses each game module. The message says that a RobloxScript cannot require a non-RobloxScript module.

> [!TIP]
> `getscriptclosure(Module)()` is not a replacement. Each call gives a new value, and the game never sees your changes.

If you add a cache of your own, use the instance as the key. Two modules can have the same name and the same code.

## What finalUNC checks

One check loads a module and then lets a game script require it too. Both must get the same table.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| loads a game module | Core | a ModuleScript of the game runs on the executor thread and gives its table | The engine refuses game modules on a thread with the identity of a RobloxScript. Set the identity to 2 for the call, then restore it |
| gives the value of the module | Core | a module that is a plain table gives this table with each number, text and boolean | Return the value that the engine keeps for the module. If fields are missing, the module ran with a wrong environment or its error was hidden |
| gives the same value again | Core | a second call gives the same table, because the module runs only once | Call the require of the engine, which has a cache. Do not run the bytecode again for each call |
| keeps two copies apart | Core | two copies of one module give two tables with the same fields | Use the ModuleScript instance as the key of the cache, not its name, its path or its bytecode |
| shares the value between threads | Strict | a new thread gets the same table as the first thread | Keep one cache for the Luau state. Do not keep a cache for each thread or each environment |
| shares the value with the game | Strict | the executor and a game script get the same table for one module, so each sees the changes of the other | Use the module cache of the game state. A copy that only the executor sees makes every change to a game module useless |
| keeps the identity of the caller | Strict | the thread identity is the same before and after the call, also when the call raises an error | Restore the identity on each exit: after the result, after an error and after a yield |
| rejects values that are not modules | Strict | a Folder, a LocalScript and nil raise an error | Accept only a ModuleScript. Give all other values to the require of the engine, which raises the error |
<!-- checks:end -->

## See also

- [`getloadedmodules`](getloadedmodules.md): lists what ran already
- [`ismoduleloaded`](ismoduleloaded.md): asks if a module ran already
- [`getscriptclosure`](getscriptclosure.md): runs the code again and does not use the shared value
- [`getmenv`](../Environment/getmenv.md): reads the globals of a loaded module
- [`setthreadidentity`](../Reflection/setthreadidentity.md): changes the identity, as in step 1 of the notes
