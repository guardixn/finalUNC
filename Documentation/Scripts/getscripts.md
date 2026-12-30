# getscripts

Returns every `LocalScript`, `Script` and `ModuleScript` that the client has. Script explorers and code searches start with this list.

**Standard** | [Scripts](../README.md#scripts)

## Syntax

```luau
getscripts(): {BaseScript | ModuleScript}
```

## Example

```luau
local Hidden = Instance.new("LocalScript")

for _, Script in getscripts() do
    if Script == Hidden then
        print("found", Script.ClassName) -- found LocalScript
    end
end
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Scripts` | `{BaseScript \| ModuleScript}` | A new array with one entry for each script |

## Behavior

- A script does not need to run. Disabled scripts, scripts that ended and scripts without code are in the list.
- A script does not need a parent. A new `Instance.new("LocalScript")` is in the list at once.
- Instances of the class `CoreScript` are not in the list (sUNC). UNC asks for every script and does not name them, so an executor that follows only UNC fails one Strict check.
- sUNC asks for all scripts. Volt, Real and Kawaii return those in the instance cache, so a script that no Luau code touched yet can be missing. finalUNC touches each script before it looks for it.
- Scripts inside `CoreGui` and `CorePackages` are not in the list. They are ModuleScripts, so the class `CoreScript` is not enough to find them.
- A `Script` is in the list only with the `RunContext` `Client`. With `Legacy` or `Server` it never runs on the client.

## How to build it

1. Walk the instance cache in the registry. It maps each instance pointer to its userdata.
2. Add the descendants of the `DataModel`. An instance that no script touched has no userdata yet, so the cache does not know it.
3. Keep each `LuaSourceContainer`. Then remove the class `CoreScript`, the descendants of `CoreGui` and `CorePackages`, and each `Script` whose `RunContext` is not `Client`.
4. Push each instance through the cache of the engine and put it into a new table.

> [!WARNING]
> `game:GetDescendants()` alone is not enough. It never shows an instance without a parent, and hidden scripts often have none.

- `ModuleScript` does not inherit from `BaseScript`, and `CoreScript` does. A filter for `BaseScript` is wrong in both directions.
- A second userdata for the same instance is not equal to the one that the script holds, so `table.find` fails.
- A large game can have more than 10,000 scripts. Use one pass and a set of pointers.

## What finalUNC checks

One check clones a script and gives the clone no parent. In the finalUNC lobby, the list must also have a module that only a variable of a game script holds, and the server knows what is in it.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getscripts"}}
```

**Core checks (5)**

<details>
<summary>lists a LocalScript that never ran</summary>

**Expected:** a LocalScript without code in ReplicatedStorage is in the list

**How to fix:** Do not filter by thread or by running state. Walk all instances and keep each LuaSourceContainer that is not a CoreScript

</details>
<details>
<summary>lists ModuleScripts</summary>

**Expected:** a ModuleScript that nobody required is in the list

**How to fix:** ModuleScript does not inherit from BaseScript. Filter by LuaSourceContainer, not by BaseScript or LocalScript

</details>
<details>
<summary>lists the scripts of the game</summary>

**Expected:** a LocalScript that came with the game is in the list

**How to fix:** Do not return only the scripts that run now or that the executor made. Walk the instance cache in the registry, and add the descendants of the DataModel

</details>
<details>
<summary>lists only scripts</summary>

**Expected:** the list has entries, and each entry is an Instance of a script class

**How to fix:** Check the class of each instance before you add it. Tables, functions and other instances do not belong in the list

</details>
<details>
<summary>lists scripts without a parent</summary>

**Expected:** a copy of a LocalScript that has no parent is in the list. In the finalUNC lobby the list also has a module that only an upvalue of a game script holds

**How to fix:** game:GetDescendants() cannot see these scripts, and Instance.new did not make them. Walk the instance cache in the registry, or the instance list of the engine

</details>

**Edge cases (7)**

<details>
<summary>lists a new script without code</summary>

**Expected:** a new LocalScript and a new Script with the RunContext Client, both without a parent, are in the list

**How to fix:** Decide by the class and the RunContext. Do not ask for bytecode or a thread, because this list has every script and not only the ones that run

</details>
<details>
<summary>leaves out CoreScripts</summary>

**Expected:** no entry has the class CoreScript

**How to fix:** CoreScript inherits from BaseScript, so an IsA check accepts it. Remove the class CoreScript by its class name

</details>
<details>
<summary>leaves out the modules of Roblox</summary>

**Expected:** no entry is inside CoreGui or CorePackages. These places have hundreds of ModuleScripts that belong to the menu of Roblox

**How to fix:** The class CoreScript is not enough, because the interface of Roblox is made of ModuleScripts. Skip each script that is a descendant of CoreGui or CorePackages

</details>
<details>
<summary>leaves out scripts of the server</summary>

**Expected:** a Script with the RunContext Legacy is not in the list, because it never runs on the client. The same Script with the RunContext Client is

**How to fix:** For the class Script, read RunContext and keep only Client. A LocalScript and a ModuleScript have no such property that matters

</details>
<details>
<summary>lists each script once</summary>

**Expected:** no script is in the list two times

**How to fix:** If you join several sources, such as the DataModel and the scripts without a parent, keep a set of instance pointers

</details>
<details>
<summary>lists every script of a large group</summary>

**Expected:** 200 new scripts are all in the next list

**How to fix:** Do not use a buffer of a fixed size, and do not reuse a list from an earlier call

</details>
<details>
<summary>gives a new table for each call</summary>

**Expected:** a caller that clears its list does not change the next list

**How to fix:** Build a new table in each call. Do not keep the table in an upvalue or in the registry

</details>
<!-- checks:end -->

## See also

- [`getrunningscripts`](getrunningscripts.md): only the scripts that run now
- [`getmodules`](getmodules.md): only the modules
- [`getloadedmodules`](getloadedmodules.md): only the modules that ran
- [`getscriptbytecode`](getscriptbytecode.md): reads the code of a script
