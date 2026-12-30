# getgc

Returns a list of the live objects that the Luau garbage collector tracks. Use it to find a function or a table that no global leads to.

**Standard** | [Environment](../README.md#environment) | Also named `get_gc_objects`

## Syntax

```luau
getgc(IncludeTables: boolean?): {any}
```

## Example

```luau
local Secret = tostring(math.random())
local function Target()
    return Secret
end

local Marker = {[Secret] = true}

print(table.find(getgc(), Target) ~= nil) --> true
print(table.find(getgc(), Marker) ~= nil) --> false
print(table.find(getgc(true), Marker) ~= nil) --> true
print(Target() == Secret) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `IncludeTables` | boolean? | `true` adds tables to the list. The default is `false`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Objects` | {any} | A new list. The order is not defined. |

## Behavior

- The list always has Luau functions and C functions, also those of the game, of the executor and of your own script.
- With `true`, it also has tables and userdata.
- Without the argument, with `nil` and with `false`, it has no tables.
- Only objects of the current Luau state are in it. Actors have their own.
- Garbage that the collector has not removed yet can be in the list.

Executors differ here. finalUNC accepts each of these forms:

| Point | Difference |
| --- | --- |
| Userdata | sUNC and Lynx include it always. Volt and Athena include it only with `true`. |
| Threads | Volt and Athena add them with `true`. Lynx leaves them out. |
| References | Lynx, Volcano and Synapse V3 return a weak list. An entry can disappear while you read it. |

> [!TIP]
> The list can have more than 500000 entries. For one function or table, `filtergc` is faster. Do not index unknown objects, because a metamethod of the game can run. `type` and `rawequal` are safe.

## Errors

| When | What happens |
| --- | --- |
| `IncludeTables` is not a boolean | Athena raises an error. The other pages do not say. |

## How to build it

1. Stop the collector for the time of the walk (`g->GCthreshold = SIZE_MAX`).
2. Walk the pages with `luaM_visitgco(L, Context, Visitor)`. Return false from the visitor, because true means that it freed the object.
3. Skip an object if `isdead(g, o)` is true, or if a script cannot use its type (`LUA_TPROTO`, `LUA_TUPVAL`).
4. Collect the pointers in a C++ vector. After the walk, make the result table and store them with `lua_rawseti`.
5. Restore the threshold.

**Common mistakes**

- Your own walk over `allgcopages`. Current Luau keeps some objects in `allgcopages_cage` and `taggedpageset`, and `luaM_visitgco` visits all of them.
- `iswhite` as the test for dead objects. A new object is white and alive, so it is missing in the list.
- A `lua_ref` for each object, or a saved list. Nothing in it is ever collected, so the game needs more memory with each call.
- Making the result table inside the visitor. The allocation can add pages while you walk.
- Starting at the registry and following references. That misses objects that only a running stack holds.
- An index that also counts the skipped objects. The list has holes, and a loop stops early.

## What finalUNC checks

In the finalUNC lobby, a game script hides one function and one table. Each of them holds a random text that only this script and the server know, and the server says if the text from the list is right. In other games, the checks look for a function of a default module and for a table that a function of the game made.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getgc"}}
```

**Core checks (6)**

<details>
<summary>finds a new function</summary>

**Expected:** a function that was made just before the call is in the list

**How to fix:** Walk the heap with luaM\_visitgco and skip only objects for which isdead(g, o) is true. A new object is white, so a check with iswhite drops it

</details>
<details>
<summary>finds a new table with true</summary>

**Expected:** getgc(true) has a table that was made just before the call

**How to fix:** Read the first argument with luaL\_optboolean(L, 1, 0), and add objects with tt == LUA\_TTABLE when it is true

</details>
<details>
<summary>finds a function of the game</summary>

**Expected:** a function of a game script is in the list. In the finalUNC lobby it is one that no global and no module leads to

**How to fix:** Walk the whole heap of the Luau state. A list of the functions that executor scripts made, or that a search from the globals finds, does not have it

</details>
<details>
<summary>finds a table of the game</summary>

**Expected:** getgc(true) has a table that the executor did not see. In the finalUNC lobby only an upvalue of a game script holds it

**How to fix:** Walk the whole heap of the Luau state. A hook on setmetatable or on require sees only a few of the tables

</details>
<details>
<summary>keeps functions in the list with true</summary>

**Expected:** getgc(true) has functions and tables, not only tables

**How to fix:** The flag adds tables to the normal result. Do not use it to select one of the two types

</details>
<details>
<summary>leaves out tables by default</summary>

**Expected:** no entry is a table for getgc(), getgc(nil) and getgc(false)

**How to fix:** Treat a missing argument, nil and false in the same way, and skip objects with tt == LUA\_TTABLE for all three

</details>

**Edge cases (9)**

<details>
<summary>finds C functions</summary>

**Expected:** the list has math.noise and a new function from coroutine.wrap

**How to fix:** Add each object with tt == LUA\_TFUNCTION. Do not filter with isC, because C functions and Luau functions have the same type

</details>
<details>
<summary>finds userdata with true</summary>

**Expected:** getgc(true) has an object that newproxy made just before the call

**How to fix:** Add objects with tt == LUA\_TUSERDATA too. sUNC puts userdata into both forms of the list

</details>
<details>
<summary>has each object once</summary>

**Expected:** no object is in the list two times

**How to fix:** Walk the heap one time with luaM\_visitgco, and return false from the visitor. Do not walk references from the registry without a set of visited objects

</details>
<details>
<summary>has only real Luau values</summary>

**Expected:** each entry of getgc(true) has a type that a script can use, never an internal type

**How to fix:** The heap also holds Proto (LUA\_TPROTO) and UpVal (LUA\_TUPVAL) objects. Add an object only if its tt is a type that you return, and skip objects for which isdead(g, o) is true, because their memory becomes free while the script uses the list

</details>
<details>
<summary>gives a list without holes</summary>

**Expected:** the length of the list is the number of its entries. A weak list may lose entries later

**How to fix:** Raise the index only when you store an object. If the index counts the skipped objects too, a loop over the list stops at the first hole

</details>
<details>
<summary>runs no metamethods</summary>

**Expected:** the scan does not call metamethods of the objects that it finds

**How to fix:** Collect the object pointers in C++ and store them in the list with lua\_rawseti. Do not index, compare or convert the objects while you walk

</details>
<details>
<summary>leaves out functions that do not exist yet</summary>

**Expected:** a function inside a function that never ran is not in the list. After the outer function ran, it is

**How to fix:** List the closures that are in the heap. If you make a closure for each Proto, scripts find functions without upvalues that the game never made

</details>
<details>
<summary>gives a new list for each call</summary>

**Expected:** a second call does not return the table of the first call

**How to fix:** Make the result table for each call. If you keep one table and fill it again, a script loses its list when another script calls the function

</details>
<details>
<summary>keeps no object alive</summary>

**Expected:** after the script drops the list, the garbage collector removes a table that nothing else uses

**How to fix:** Store the objects only in the result table. A saved list, or a lua\_ref for each object, keeps all of them in memory

</details>
<!-- checks:end -->

## See also

- [`filtergc`](filtergc.md): finds objects by conditions
- [`getreg`](../Debug/getreg.md): the table of references of the engine
- [`getallthreads`](../Threads/getallthreads.md): the threads
- sUNC: <https://docs.sunc.io/Environment/getgc/>
- Volt docs: <https://volt.rs/docs/environment/getgc>
