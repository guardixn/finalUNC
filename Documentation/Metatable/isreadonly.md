# isreadonly

Says whether a table is read-only. Check it before you change a metatable of the game, so you can put the same state back later.

**Standard** | Metatable

## Syntax

```luau
isreadonly(Table: {[any]: any}): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Table` | {[any]: any} | The table to look at. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `State` | boolean | `true` if the table is read-only, `false` if you can write to it. |

## Behavior

- The function gives the same result as `table.isfrozen`.
- It sees the change from `setreadonly`, `makereadonly`, `makewritable` and `table.freeze`.
- A `__metatable` field does not make a table read-only.
- The call does not change the table and does not run a metamethod.

## Errors

| When | What happens |
| --- | --- |
| `Table` is not a table | The function raises an error, as `table.isfrozen` does. |

## Example

```luau
local Meta = getrawmetatable(game)

print(isreadonly({})) --> false
print(isreadonly(table.freeze({}))) --> true
print(isreadonly(Meta)) --> true
```

## Notes for executor developers

```cpp
static int isreadonly(lua_State* L)
{
    luaL_checktype(L, 1, LUA_TTABLE);
    lua_pushboolean(L, lua_getreadonly(L, 1));
    return 1;
}
```

**Common mistakes**

- Comparing the `readonly` byte with 1. A frozen table that has a metamethod holds 3, because bit value 2 marks the metamethod cache.
- Pushing the byte as a number. 0 is a true value in Luau, so `if isreadonly(Table) then` always runs.
- Trying a write to see if it fails. It adds data to the table and can run `__newindex`.

## What finalUNC checks

finalUNC freezes a table with `table.freeze` of a game script. Your own `table.freeze` does not see that call, so the function must use the real state of the table.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| false for a new table | Core | a table that nothing locked gives exactly false | Push the result with lua_pushboolean(L, lua_getreadonly(L, 1)). A number such as 0 is a true value in Luau, so push a boolean |
| true for a frozen table | Core | a table from table.freeze gives exactly true | Read the read-only state of the given LuaTable with lua_getreadonly. It is the same state that table.freeze sets |
| true for a table that the game froze | Core | after table.freeze of a game script, the table gives exactly true | Read the byte in the header of the LuaTable. A list of the tables that your own table.freeze got does not have those of the game |
| true for a frozen metatable | Core | a frozen table that has a metamethod gives exactly true | Do not compare the readonly byte with 1. A frozen table with a metamethod cache has the value 3, so test for a value that is not zero |
| agrees with table.isfrozen for game | Strict | the result for the metatable of game is the same as the result of table.isfrozen, which is normally true | Read the table that you received. Do not compare it with a list of known tables, and do not return a saved state |
| does not write to the table | Strict | the call adds no key and does not run __newindex | Read the state with lua_getreadonly. Do not try a write to see if it fails, because a write runs __newindex and changes data |
| ignores a locked metatable | Strict | a writable table whose metatable has a __metatable field gives false | The __metatable field does not make a table read-only. Read only the state of the table itself |
| follows setreadonly | Strict | after each call of setreadonly, the result is the same as the result of table.isfrozen | Both functions must use the same state in the LuaTable header. Do not keep a separate list of locked tables |
| refuses a value that is not a table | Strict | a call with a string raises an error, as table.isfrozen does | Start with luaL_checktype(L, 1, LUA_TTABLE). Without the check, lua_getreadonly reads memory that is not a table |
<!-- checks:end -->

## See also

- [`setreadonly`](setreadonly.md): changes the state
- [`iswritable`](iswritable.md): the opposite question
- sUNC: <https://docs.sunc.su/Metatable/isreadonly/>
