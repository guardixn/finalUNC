# getmodules

Returns every `ModuleScript` that the client has, required or not. Use it to find a module before the game loads it.

**Optional** | Scripts

## Syntax

```luau
getmodules(): {ModuleScript}
```

## Parameters

This function has no parameters.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Modules` | `{ModuleScript}` | An array with one entry for each module |

## Behavior

- Modules that nobody required are in the list. For the loaded ones only, use `getloadedmodules`.
- Modules without a parent are in the list too.
- No other class is in the list.
- Volt and Kawaii return the modules in the instance cache, so a module that no Luau code touched yet can be missing. finalUNC touches each module before it looks for it.
- No source says what happens with the modules of Roblox itself, so finalUNC does not check them.

## Errors

`getmodules` raises no errors.

## Example

```luau
local Module = Instance.new("ModuleScript")

print(table.find(getmodules(), Module) ~= nil) -- true
print(table.find(getloadedmodules(), Module) ~= nil) -- false
```

## Notes for executor developers

Use the walk of `getscripts` and keep only the class `ModuleScript`.

> [!TIP]
> Test your list with three modules: one of the game that nobody required, one from `Instance.new` without a parent, and one that is already loaded. Each of them catches another mistake.

- A walk that starts from `getloadedmodules` misses each module that nobody required.
- A walk that starts from `game:GetDescendants()` misses each module without a parent.

## What finalUNC checks

One check clones a module and gives the clone no parent. In the finalUNC lobby, the list must also have a module that only a variable of a game script holds, and the server knows what is in it.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| lists a module that nobody required | Core | a new ModuleScript in ReplicatedStorage is in the list | Do not return the list of getloadedmodules. Walk all instances and keep each ModuleScript, whatever its load state is |
| lists the modules of the game | Core | a ModuleScript that came with the game is in the list | Do not return only the modules that the executor made. Walk the instance cache in the registry, and add the descendants of the DataModel |
| lists only ModuleScripts | Core | each entry is a ModuleScript, and a LocalScript is not in the list | Do not return the list of getscripts. Filter by the class ModuleScript, not by LuaSourceContainer |
| lists modules without a parent | Core | a copy of a game module that has no parent is in the list. In the finalUNC lobby the list also has a module that only an upvalue of a game script holds | game:GetDescendants() cannot see these modules, and Instance.new did not make them. Walk the instance cache in the registry, or the instance list of the engine |
| keeps a module after require | Strict | a module is in the list before and after require | Do not filter by load state. getmodules also contains the modules of getloadedmodules |
| lists each module once | Strict | no module is in the list two times | If you join several sources, such as the DataModel and the modules without a parent, keep a set of instance pointers |
<!-- checks:end -->

## See also

- [`getloadedmodules`](getloadedmodules.md): only the modules that ran
- [`ismoduleloaded`](ismoduleloaded.md): asks about one module
- [`getscripts`](getscripts.md): also lists the other script classes
- [`require`](require.md): loads a module
