# makewritable

Makes a read-only table writable again. It is the short form of `setreadonly(Table, false)`, and scripts call it before they change the metatable of `game`.

**Extended** | [Metatable](../README.md#metatable) | Also named `makewriteable`

## Syntax

```luau
makewritable(Table: {[any]: any}): ()
```

## Example

```luau
local List = table.freeze({1, 2, 3})

makewritable(List)
table.insert(List, 4)

print(#List) --> 4
print(table.isfrozen(List)) --> false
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

## How to build it

Call `lua_setreadonly(L, 1, false)` and register both spellings. Volt and Seliware write `makewritable`. Potassium, Wave and Volcano write `makewriteable`.

**Common mistakes**

- `readonly &= ~1`. A frozen table with a metamethod also has bit value 2, so it stays locked.
- `readonly = 0`. The `array` pointer of such a table stays in the middle of its block, and a later resize or collection damages the heap.
- `table.clone`. The clone is writable, but the table that all other code uses stays locked.

## What finalUNC checks

finalUNC freezes a table with `table.freeze` of a game script. Your own `table.freeze` does not see that call, so the function must use the real state of the table. In the finalUNC lobby, a frozen table of a game script gets a random text from the server, and the server asks this script what it reads.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"makewritable"}}
```

**Core checks (4)**

<details>
<summary>unlocks the given table</summary>

**Expected:** the frozen table itself can be changed, and table.isfrozen returns false

**How to fix:** Call lua\_setreadonly(L, 1, false) on the argument. A clone from table.clone is writable, but the original table stays locked

</details>
<details>
<summary>unlocks a table that the game froze</summary>

**Expected:** after table.freeze of a game script, the table can be changed, and table.isfrozen of a game script gives false

**How to fix:** Clear the read-only state of the LuaTable with lua\_setreadonly. Luau has no function for that, so a list of the tables that your own table.freeze got cannot work

</details>
<details>
<summary>the game reads a value that was written after the unlock</summary>

**Expected:** in the finalUNC lobby, a table that a game script froze before the executor started gets a random text, and the game script reads this text

**How to fix:** Clear the read-only state of the LuaTable with lua\_setreadonly. A clone, or a list of the tables that your own table.freeze got, leaves the table of the game locked

</details>
<details>
<summary>array can grow after the unlock</summary>

**Expected:** table.insert adds a fourth value, and the first three values stay

**How to fix:** Let lua\_setreadonly change the state. A direct write to the readonly byte can leave the array pointer in the wrong place, and the next resize then fails

</details>

**Edge cases (3)**

<details>
<summary>unlocks a metatable with metamethods</summary>

**Expected:** a new \_\_index is used at once, and the array values of the metatable stay

**How to fix:** Do not use readonly &= ~1. A frozen metatable has the values 1 and 2 in that byte, and the cache of old metamethods must be removed by luaH\_setreadonly

</details>
<details>
<summary>accepts a writable table</summary>

**Expected:** a table that is already writable stays writable, and there is no error

**How to fix:** Do not raise an error when the table is not frozen. The function has the same result as setreadonly(Table, false)

</details>
<details>
<summary>ignores a locked metatable</summary>

**Expected:** a frozen table whose metatable has a \_\_metatable field is unlocked

**How to fix:** Do not check the \_\_metatable field of the metatable. Only the read-only state of the table matters

</details>
<!-- checks:end -->

## See also

- [`makereadonly`](makereadonly.md): locks it again
- [`setreadonly`](setreadonly.md): the standard function, with the details
- Volt docs: <https://volt.rs/docs/metatable/makewritable>
