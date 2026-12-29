# makereadonly

Makes a table read-only. It is the short form of `setreadonly(Table, true)`, usually the last line of a hook on a metatable.

**Extended** | Metatable

## Syntax

```luau
makereadonly(Table: {[any]: any}): ()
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

## Example

```luau
local Table = {Value = 1}

makereadonly(Table)

print(table.isfrozen(Table)) --> true
print((pcall(rawset, Table, "Value", 2))) --> false
print(Table.Value) --> 1
```

## Notes for executor developers

Call `lua_setreadonly(L, 1, true)`. It accepts each table, also one that is already frozen. The page of `setreadonly` explains why you must not write the `readonly` byte yourself.

**Common mistakes**

- Returning a frozen copy. The caller keeps the original table, and that one stays writable.
- A `__newindex` that refuses writes. `rawset` and the table library ignore it.

## What finalUNC checks

finalUNC asks `table.isfrozen` and `rawset` of a game script, because only a real lock stops them.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| locks the given table | Core | writes to old and new keys of the given table fail, and the old value stays | Call lua_setreadonly(L, 1, true) on the argument. A frozen copy as the result leaves the original table writable |
| uses the read-only state of the VM | Core | table.isfrozen returns true, and rawset fails | Set the read-only state of the LuaTable. A __newindex metamethod does not stop rawset, and table.isfrozen does not see it |
| the game sees the lock | Core | table.isfrozen of a game script gives true, and rawset of a game script fails | Set the read-only state of the LuaTable with lua_setreadonly. If your own table library only remembers that the table is locked, the game can still write to it |
| handles a locked metatable | Strict | a table whose metatable has a __metatable field is locked, or the call raises an error as table.freeze does | Call lua_setreadonly, which does not look at the metatable. Never return without an error while the table is still writable |
| keeps the content | Strict | array values, keys and the metamethods are the same after the lock | Do not write the readonly byte. luaH_setreadonly moves the array part when it adds the metamethod cache, so let it do the work |
<!-- checks:end -->

## See also

- [`makewritable`](makewritable.md): the opposite
- [`setreadonly`](setreadonly.md): both directions in one function, with the details
- Volt docs: <https://volt.rs/docs/metatable/makereadonly>
