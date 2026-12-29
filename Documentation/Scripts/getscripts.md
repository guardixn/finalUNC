# getscripts

Returns every `LocalScript`, `Script` and `ModuleScript` that the client has. Script explorers and code searches start with this list.

**Standard** | Scripts

## Syntax

```luau
getscripts(): {BaseScript | ModuleScript}
```

## Parameters

This function has no parameters.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Scripts` | `{BaseScript \| ModuleScript}` | A new array with one entry for each script |

## Behavior

- A script does not need to run. Disabled scripts, scripts that ended and scripts without code are in the list.
- A script does not need a parent. A new `Instance.new("LocalScript")` is in the list at once.
- Instances of the class `CoreScript` are not in the list (sUNC). UNC asks for every script and does not name them, so an executor that follows only UNC fails one Strict check.
- sUNC asks for all scripts. Volt, Real and Kawaii return those in the instance cache, so a script that no Luau code touched yet can be missing. finalUNC touches each script before it looks for it.
- Executors differ for a server `Script`, which has no code on the client, and for modules inside `CoreGui` and `CorePackages`. finalUNC does not check these two.

## Errors

`getscripts` raises no errors.

## Example

```luau
local Hidden = Instance.new("LocalScript")

for _, Script in getscripts() do
    if Script == Hidden then
        print("found", Script.ClassName) -- found LocalScript
    end
end
```

## Notes for executor developers

1. Walk the instance cache in the registry. It maps each instance pointer to its userdata.
2. Add the descendants of the `DataModel`. An instance that no script touched has no userdata yet, so the cache does not know it.
3. Keep each `LuaSourceContainer`, then remove the class `CoreScript`.
4. Push each instance through the cache of the engine and put it into a new table.

> [!WARNING]
> `game:GetDescendants()` alone is not enough. It never shows an instance without a parent, and hidden scripts often have none.

- `ModuleScript` does not inherit from `BaseScript`, and `CoreScript` does. A filter for `BaseScript` is wrong in both directions.
- A second userdata for the same instance is not equal to the one that the script holds, so `table.find` fails.
- A large game can have more than 10,000 scripts. Use one pass and a set of pointers.

## What finalUNC checks

One check clones a script and gives the clone no parent. In the finalUNC lobby, the list must also have a module that only a variable of a game script holds, and the server knows what is in it.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| lists a LocalScript that never ran | Core | a LocalScript without code in ReplicatedStorage is in the list | Do not filter by thread or by running state. Walk all instances and keep each LuaSourceContainer that is not a CoreScript |
| lists ModuleScripts | Core | a ModuleScript that nobody required is in the list | ModuleScript does not inherit from BaseScript. Filter by LuaSourceContainer, not by BaseScript or LocalScript |
| lists the scripts of the game | Core | a LocalScript that came with the game is in the list | Do not return only the scripts that run now or that the executor made. Walk the instance cache in the registry, and add the descendants of the DataModel |
| lists only scripts | Core | the list has entries, and each entry is an Instance of a script class | Check the class of each instance before you add it. Tables, functions and other instances do not belong in the list |
| lists scripts without a parent | Core | a copy of a LocalScript that has no parent is in the list. In the finalUNC lobby the list also has a module that only an upvalue of a game script holds | game:GetDescendants() cannot see these scripts, and Instance.new did not make them. Walk the instance cache in the registry, or the instance list of the engine |
| leaves out CoreScripts | Strict | no entry has the class CoreScript | CoreScript inherits from BaseScript, so an IsA check accepts it. Remove the class CoreScript by its class name |
| lists each script once | Strict | no script is in the list two times | If you join several sources, such as the DataModel and the scripts without a parent, keep a set of instance pointers |
| lists every script of a large group | Strict | 200 new scripts are all in the next list | Do not use a buffer of a fixed size, and do not reuse a list from an earlier call |
| gives a new table for each call | Strict | a caller that clears its list does not change the next list | Build a new table in each call. Do not keep the table in an upvalue or in the registry |
<!-- checks:end -->

## See also

- [`getrunningscripts`](getrunningscripts.md): only the scripts that run now
- [`getmodules`](getmodules.md): only the modules
- [`getloadedmodules`](getloadedmodules.md): only the modules that ran
- [`getscriptbytecode`](getscriptbytecode.md): reads the code of a script
