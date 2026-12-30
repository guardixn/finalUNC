# iswritable

Says whether a table can be changed. It is the opposite of `isreadonly`, and it exists so that a condition reads better.

**Optional** | [Metatable](../README.md#metatable) | Also named `iswriteable`

## Syntax

```luau
iswritable(Table: {[any]: any}): boolean
```

## Example

```luau
local Table = {Value = 1}

print(iswritable(Table)) --> true
table.freeze(Table)
print(iswritable(Table)) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Table` | {[any]: any} | The table to look at. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `State` | boolean | `true` if you can write to the table, `false` if it is read-only. |

## Behavior

- The result is always the opposite of `table.isfrozen(Table)`.
- A `__metatable` field does not matter.
- The call does not change the table and does not run a metamethod.

## Errors

| When | What happens |
| --- | --- |
| `Table` is not a table | Athena documents an error. The other public pages do not name one. |

## How to build it

Check the type with `luaL_checktype(L, 1, LUA_TTABLE)`, then push `!lua_getreadonly(L, 1)` with `lua_pushboolean`.

**Common mistakes**

- `readonly != 1` as the test. A frozen table with a metamethod holds 3 in that byte, and the function then calls it writable.
- Only one of the two spellings. Volt writes `iswritable`, and Wave has `iswriteable`.

## What finalUNC checks

finalUNC freezes a table with `table.freeze` of a game script. Your own `table.freeze` does not see that call, so the function must use the real state of the table.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"iswritable"}}
```

**Core checks (3)**

<details>
<summary>true for a new table</summary>

**Expected:** a table that nothing locked gives exactly true

**How to fix:** Push the result with lua\_pushboolean(L, !lua\_getreadonly(L, 1)). If the result is false here, the value is not inverted

</details>
<details>
<summary>false for a frozen table</summary>

**Expected:** a table from table.freeze gives exactly false

**How to fix:** Read the read-only state of the given LuaTable. It is the same state that table.freeze sets

</details>
<details>
<summary>false for a table that the game froze</summary>

**Expected:** after table.freeze of a game script, the table gives exactly false

**How to fix:** Read the byte in the header of the LuaTable. A list of the tables that your own table.freeze got does not have those of the game

</details>

**Edge cases (3)**

<details>
<summary>false for a frozen metatable</summary>

**Expected:** a frozen table that has a metamethod gives exactly false

**How to fix:** Do not use readonly != 1 as the test. A frozen table with a metamethod cache has the value 3, and that table is read-only too

</details>
<details>
<summary>does not write to the table</summary>

**Expected:** the call adds no key and does not run \_\_newindex

**How to fix:** Read the state with lua\_getreadonly. Do not try a write, because a write runs \_\_newindex and changes data

</details>
<details>
<summary>follows setreadonly</summary>

**Expected:** after each call of setreadonly, the result is the opposite of the result of table.isfrozen

**How to fix:** Read the state in the LuaTable header at each call. Do not keep a separate list of locked tables

</details>
<!-- checks:end -->

## See also

- [`isreadonly`](isreadonly.md): the standard function
- [`makewritable`](makewritable.md): unlocks the table
- Volt docs: <https://volt.rs/docs/metatable/iswritable>
