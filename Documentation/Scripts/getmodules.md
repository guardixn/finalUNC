# getmodules

Returns every `ModuleScript` that the client has, required or not. Use it to find a module before the game loads it.

**Optional** | [Scripts](../README.md#scripts)

## Syntax

```luau
getmodules(): {ModuleScript}
```

## Example

```luau
local Module = Instance.new("ModuleScript")

print(table.find(getmodules(), Module) ~= nil) -- true
print(table.find(getloadedmodules(), Module) ~= nil) -- false
```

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

## How to build it

Use the walk of `getscripts` and keep only the class `ModuleScript`.

> [!TIP]
> Test your list with three modules: one of the game that nobody required, one from `Instance.new` without a parent, and one that is already loaded. Each of them catches another mistake.

- A walk that starts from `getloadedmodules` misses each module that nobody required.
- A walk that starts from `game:GetDescendants()` misses each module without a parent.

## What finalUNC checks

One check clones a module and gives the clone no parent. In the finalUNC lobby, the list must also have a module that only a variable of a game script holds, and the server knows what is in it.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getmodules"}}
```

**Core checks (4)**

<details>
<summary>lists a module that nobody required</summary>

**Expected:** a new ModuleScript in ReplicatedStorage is in the list

**How to fix:** Do not return the list of getloadedmodules. Walk all instances and keep each ModuleScript, whatever its load state is

</details>
<details>
<summary>lists the modules of the game</summary>

**Expected:** a ModuleScript that came with the game is in the list

**How to fix:** Do not return only the modules that the executor made. Walk the instance cache in the registry, and add the descendants of the DataModel

</details>
<details>
<summary>lists only ModuleScripts</summary>

**Expected:** each entry is a ModuleScript, and a LocalScript is not in the list

**How to fix:** Do not return the list of getscripts. Filter by the class ModuleScript, not by LuaSourceContainer

</details>
<details>
<summary>lists modules without a parent</summary>

**Expected:** a copy of a game module that has no parent is in the list. In the finalUNC lobby the list also has a module that only an upvalue of a game script holds

**How to fix:** game:GetDescendants() cannot see these modules, and Instance.new did not make them. Walk the instance cache in the registry, or the instance list of the engine

</details>

**Edge cases (2)**

<details>
<summary>keeps a module after require</summary>

**Expected:** a module is in the list before and after require

**How to fix:** Do not filter by load state. getmodules also contains the modules of getloadedmodules

</details>
<details>
<summary>lists each module once</summary>

**Expected:** no module is in the list two times

**How to fix:** If you join several sources, such as the DataModel and the modules without a parent, keep a set of instance pointers

</details>
<!-- checks:end -->

## See also

- [`getloadedmodules`](getloadedmodules.md): only the modules that ran
- [`ismoduleloaded`](ismoduleloaded.md): asks about one module
- [`getscripts`](getscripts.md): also lists the other script classes
- [`require`](require.md): loads a module
