# getobjectreferences

Returns every living table, function and thread that holds an object. Use it to find out who keeps a table alive, or where a script stores its data.

**Optional** | [Closures](../README.md#closures) | Also named `get_object_references`

## Syntax

```luau
getobjectreferences(Object: any): {any}
```

## Example

```luau
local Settings = {
    Volume = 5
}

local Holder = {
    Settings = Settings
}

local References = getobjectreferences(Settings)

print(table.find(References, Holder) ~= nil) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `any` | A value that the garbage collector tracks, such as a table, a function, an Instance or a thread |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Holders` | `{any}` | A list of tables, functions and threads in no fixed order |

## Behavior

- A table is in the list if the object is one of its keys, one of its values, or its metatable.
- A Luau function is in the list if the object is one of its upvalues or its environment.
- A thread is in the list if the object is on its stack or is its table of globals.
- The function that calls `getobjectreferences` can be in the list too, because it holds the object.

For a function, [`getfunctionreferences`](getfunctionreferences.md) gives the same kind of list. The function walks the whole heap, so it is slow in a large game. Call it once and keep the result.

## Errors

| When | What happens |
| --- | --- |
| `Object` is missing | An error |
| `Object` is a number | An error |
| The heap changes during the walk | Madium can raise an error. A new call usually works, and finalUNC tries five times. |

## How to build it

Walk the garbage collector pages with `luaM_visitgco`. Skip objects that `isdead` reports.

- **Tables:** compare the array part up to `sizearray`, the key and the value of each node, and `metatable`.
- **Luau closures:** compare `env` and each entry in `uprefs`. If the entry is an `UpVal`, follow its `v` pointer.
- **C closures:** compare `upvals`.
- **Threads:** compare `gt` and the values from `stack` to `top`.
- **Keys of nodes.** A node key is a `TKey` and not a `TValue`. Use `getnodekey` before you compare it.

Collect the pointers first and make the Luau table later. A push can allocate memory and start the garbage collector during the walk.

finalUNC also asks for a table of a game script, and that script made the holder before your executor started. Only a walk of the heap finds it.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getobjectreferences"}}
```

**Core checks (2)**

<details>
<summary>finds the tables that hold the object</summary>

**Expected:** a table with the object as a value and a table with the object as a key are in the list, and a table without it is not

**How to fix:** Walk the heap with luaM\_visitgco. For each table, compare the array part and both sides of each node with the pointer of the object

</details>
<details>
<summary>finds a table of the game</summary>

**Expected:** the table that a script of the lobby returned is in the list for one of its entries

**How to fix:** Walk all pages of the heap. A list of the tables that your scripts made misses the tables of the game

</details>

**Edge cases (4)**

<details>
<summary>finds a table through its metatable</summary>

**Expected:** a table whose metatable is the object is in the list

**How to fix:** Compare the metatable field of each table too. It is not an entry of the table

</details>
<details>
<summary>finds a function that captured the object</summary>

**Expected:** a Luau function with the object as an upvalue is in the list, and so is a function that has the object as its environment

**How to fix:** For each Luau closure, compare env and each entry of uprefs, and follow the v pointer if the slot holds an UpVal

</details>
<details>
<summary>finds a thread that holds the object</summary>

**Expected:** a suspended coroutine with the object in a local is in the list

**How to fix:** For each thread, compare the values from stack up to top. A suspended thread keeps its locals there

</details>
<details>
<summary>refuses values that are not objects</summary>

**Expected:** nil and a number raise an error

**How to fix:** Check that the argument is a value that the garbage collector knows (iscollectable) before you start the walk

</details>
<!-- checks:end -->

## See also

- [`getfunctionreferences`](getfunctionreferences.md): returns every living table, function and thread that holds a function
- [`getgc`](../Environment/getgc.md): returns a list of the live objects that the Luau garbage collector tracks
- [`filtergc`](../Environment/filtergc.md): searches the live Luau heap for functions or tables that match each given condition
