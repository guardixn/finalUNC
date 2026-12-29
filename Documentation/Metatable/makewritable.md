# makewritable

Makes a read-only table writable again. It is the short form of `setreadonly(Table, false)`, and scripts call it before they change the metatable of `game`.

**Extended** | Metatable | Also: `makewriteable`

## Syntax

```luau
makewritable(Table: {[any]: any}): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Table` | {[any]: any} | The table to unlock. |

## Returns

Nothing. Use the table that you gave to the function.

## Behavior

- The function does the same as `setreadonly(Table, false)`.
- It unlocks the given table itself. It does not make a copy.
- The content and the metatable stay the same.
- A table that is already writable stays writable, without an error.
- A `__metatable` field does not matter.

## Errors

| When | What happens |
| --- | --- |
| `Table` is not a table | Athena documents an error. The other public pages do not name one. |

## Example

```luau
local List = table.freeze({1, 2, 3})

makewritable(List)
table.insert(List, 4)

print(#List) --> 4
print(table.isfrozen(List)) --> false
```

## Notes for executor developers

Call `lua_setreadonly(L, 1, false)` and register both spellings. Volt and Seliware write `makewritable`. Potassium, Wave and Volcano write `makewriteable`.

**Common mistakes**

- `readonly &= ~1`. A frozen table with a metamethod also has bit value 2, so it stays locked.
- `readonly = 0`. The `array` pointer of such a table stays in the middle of its block, and a later resize or collection damages the heap.
- `table.clone`. The clone is writable, but the table that all other code uses stays locked.

## What finalUNC checks

finalUNC freezes a table with `table.freeze` of a game script. Your own `table.freeze` does not see that call, so the function must use the real state of the table. In the finalUNC lobby, a frozen table of a game script gets a random text from the server, and the server asks this script what it reads.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| unlocks the given table | Core | the frozen table itself can be changed, and table.isfrozen returns false | Call lua_setreadonly(L, 1, false) on the argument. A clone from table.clone is writable, but the original table stays locked |
| unlocks a table that the game froze | Core | after table.freeze of a game script, the table can be changed, and table.isfrozen of a game script gives false | Clear the read-only state of the LuaTable with lua_setreadonly. Luau has no function for that, so a list of the tables that your own table.freeze got cannot work |
| the game reads a value that was written after the unlock | Core | in the finalUNC lobby, a table that a game script froze before the executor started gets a random text, and the game script reads this text | Clear the read-only state of the LuaTable with lua_setreadonly. A clone, or a list of the tables that your own table.freeze got, leaves the table of the game locked |
| array can grow after the unlock | Core | table.insert adds a fourth value, and the first three values stay | Let lua_setreadonly change the state. A direct write to the readonly byte can leave the array pointer in the wrong place, and the next resize then fails |
| unlocks a metatable with metamethods | Strict | a new __index is used at once, and the array values of the metatable stay | Do not use readonly &= ~1. A frozen metatable has the values 1 and 2 in that byte, and the cache of old metamethods must be removed by luaH_setreadonly |
| accepts a writable table | Strict | a table that is already writable stays writable, and there is no error | Do not raise an error when the table is not frozen. The function has the same result as setreadonly(Table, false) |
| ignores a locked metatable | Strict | a frozen table whose metatable has a __metatable field is unlocked | Do not check the __metatable field of the metatable. Only the read-only state of the table matters |
<!-- checks:end -->

## See also

- [`makereadonly`](makereadonly.md): locks it again
- [`setreadonly`](setreadonly.md): the standard function, with the details
- Volt docs: <https://volt.rs/docs/metatable/makewritable>
