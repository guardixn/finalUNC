# makereadonly

Makes a table read-only. It is the short form of `setreadonly(Table, true)`, usually the last line of a hook on a metatable.

**Extended** | [Metatable](../README.md#metatable)

## Syntax

```luau
makereadonly(Table: {[any]: any}): ()
```

## Example

```luau
local Table = {Value = 1}

makereadonly(Table)

print(table.isfrozen(Table)) --> true
print((pcall(rawset, Table, "Value", 2))) --> false
print(Table.Value) --> 1
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Table` | {[any]: any} | The table to lock. |

## Returns

Nothing. Use the table that you gave to the function.

## Behavior

- The table is frozen afterwards: `table.isfrozen` gives `true`, and each write fails, also `rawset`.
- The content and the metatable stay the same.
- Tables inside it stay writable.
- Executors can differ for a table whose metatable has a `__metatable` field. Potassium locks it. An executor that uses `table.freeze` raises an error. Both are accepted here.

## Errors

| When | What happens |
| --- | --- |
| `Table` is not a table | Athena documents an error. The other public pages do not name one. |
| The metatable of the table is locked | The table is locked, or the function raises an error. |

## How to build it

Call `lua_setreadonly(L, 1, true)`. It accepts each table, also one that is already frozen. The page of `setreadonly` explains why you must not write the `readonly` byte yourself.

**Common mistakes**

- Returning a frozen copy. The caller keeps the original table, and that one stays writable.
- A `__newindex` that refuses writes. `rawset` and the table library ignore it.

## What finalUNC checks

finalUNC asks `table.isfrozen` and `rawset` of a game script, because only a real lock stops them.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"makereadonly"}}
```

**Core checks (3)**

<details>
<summary>locks the given table</summary>

**Expected:** writes to old and new keys of the given table fail, and the old value stays

**How to fix:** Call lua\_setreadonly(L, 1, true) on the argument. A frozen copy as the result leaves the original table writable

</details>
<details>
<summary>uses the read-only state of the VM</summary>

**Expected:** table.isfrozen returns true, and rawset fails

**How to fix:** Set the read-only state of the LuaTable. A \_\_newindex metamethod does not stop rawset, and table.isfrozen does not see it

</details>
<details>
<summary>the game sees the lock</summary>

**Expected:** table.isfrozen of a game script gives true, and rawset of a game script fails

**How to fix:** Set the read-only state of the LuaTable with lua\_setreadonly. If your own table library only remembers that the table is locked, the game can still write to it

</details>

**Edge cases (2)**

<details>
<summary>handles a locked metatable</summary>

**Expected:** a table whose metatable has a \_\_metatable field is locked, or the call raises an error as table.freeze does

**How to fix:** Call lua\_setreadonly, which does not look at the metatable. Never return without an error while the table is still writable

</details>
<details>
<summary>keeps the content</summary>

**Expected:** array values, keys and the metamethods are the same after the lock

**How to fix:** Do not write the readonly byte. luaH\_setreadonly moves the array part when it adds the metamethod cache, so let it do the work

</details>
<!-- checks:end -->

## See also

- [`makewritable`](makewritable.md): the opposite
- [`setreadonly`](setreadonly.md): both directions in one function, with the details
- Volt docs: <https://volt.rs/docs/metatable/makereadonly>
