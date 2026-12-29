# getloadedmodules

Returns every `ModuleScript` whose code ran to its end through `require`. These modules hold live tables of the game that a script can read or change.

**Standard** | Scripts

## Syntax

```luau
getloadedmodules(): {ModuleScript}
```

## Parameters

This function has no parameters.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Modules` | `{ModuleScript}` | An array with each loaded module once |

## Behavior

- A module enters the list when `require` returned its value. It does not matter if the game or the executor called `require`.
- A copy of a loaded module is not loaded. It needs its own `require`.
- A loaded module without a parent stays in the list.
- A module whose code raised an error is not in the list (sUNC).
- Executors differ for the modules of Roblox itself. UNC has a boolean argument that removes them, and other executors have no argument. Do not count on them.

## Errors

A call without arguments raises no error.

## Example

```luau
local Module = game:GetService("ReplicatedStorage"):FindFirstChildWhichIsA("ModuleScript", true):Clone()

print(table.find(getloadedmodules(), Module) ~= nil) -- false
require(Module)
print(table.find(getloadedmodules(), Module) ~= nil) -- true
```

The example needs a module in `ReplicatedStorage` that does not use `script.Parent`, because the copy has no parent.

## Notes for executor developers

The engine keeps a load state and a result for each `ModuleScript` in each global state. Walk the modules and read this state.

> [!WARNING]
> Do not search functions in the garbage collector. A module that returns only data leaves no function behind, so you miss it. A function from `getscriptclosure` has the module as its `script` global, although the module never ran.

- A list of your own `require` calls does not contain the modules that the game loaded.
- If `require` fails too, repair `require` first. A version that runs the bytecode by itself never changes the state in the engine.
- Build a new table for each call.

## What finalUNC checks

For one check, a game script requires a new copy of a module, so a list of the calls of the executor is not enough. In the finalUNC lobby, another module has no parent and holds a random text that only the server knows.

One check needs a module that fails. It loads a copy of a default control module without its parent, so the console shows one error from this copy.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| the list follows require | Core | a module is not in the list before require, and it is in the list after require | Read the load state that the engine keeps for each ModuleScript. If your require does not use the engine module cache, fix that first |
| the list follows a require of the game | Core | a new module is not in the list before a game script requires it, and it is in the list after that | Read the load state that the engine keeps for each ModuleScript in the Luau state of the game. A list of the require calls of the executor does not have this module |
| lists only ModuleScripts | Core | the list has entries, and each entry is a ModuleScript | Return the ModuleScript instances, not the values that they return, and leave out LocalScripts |
| tells two copies apart | Strict | if two modules have the same code and only one was required, only that one is in the list | Compare instances. Do not find modules by name, by bytecode or by a shared proto |
| does not search the script global of functions | Strict | a module that nobody required is not in the list, although a function has it as its script global | Do not scan the garbage collector for functions whose environment has a ModuleScript in script. Read the load state that the engine keeps for each module |
| lists a module once | Strict | a module that was required two times has one entry | Add one entry for each ModuleScript, not one for each require call or for each closure of the module |
| lists modules that the game loaded | Strict | a module that a script of the game required is in the list. In the finalUNC lobby it is one without a parent | Do not track only the require calls of the executor, and do not search only the descendants of game. Read the load state of all modules in the game state |
| leaves out a module of the game that nobody required | Strict | a game module whose code never ran is not in the list, next to a game module that ran | Filter by the load state, not by the place in the game. Do not return the list of getmodules |
| leaves out a module that raised an error | Strict | a module whose code stopped with an error is not in the list | The engine has two states for a module that ended: with a value and with an error. Add a module only for the first one |
| gives a new table for each call | Strict | a caller that clears its list does not change the next list | Build a new table in each call. Do not keep the table in an upvalue or in the registry |
<!-- checks:end -->

## See also

- [`ismoduleloaded`](ismoduleloaded.md): asks about one module
- [`getmodules`](getmodules.md): also lists the modules that nobody required
- [`require`](require.md): loads a module
- [`getmenv`](../Environment/getmenv.md): reads the globals of a loaded module
