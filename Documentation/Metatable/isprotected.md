# isprotected

Says whether a table has a metatable that is locked with a `__metatable` field. For such a table, `getmetatable` gives the field and `setmetatable` raises an error, so a script needs `getrawmetatable`.

**Optional** | [Metatable](../README.md#metatable)

## Syntax

```luau
isprotected(Table: {[any]: any}): boolean
```

## Example

```luau
local Open = setmetatable({}, {__index = {}})
local Locked = setmetatable({}, {__metatable = "locked"})

print(isprotected(Open)) --> false
print(isprotected(Locked)) --> true
print(isprotected(table.freeze({}))) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Table` | {[any]: any} | The table to check. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `State` | boolean | `true` if the metatable has a `__metatable` field, otherwise `false`. |

## Behavior

- A table without a metatable gives `false`, and so does a table with an open metatable.
- The read-only state does not count. Use `isreadonly` for that.
- In Lynx, a `__metatable` field with the value `false` is a lock too. The other documents do not name this case.
- Synapse V3 had another meaning: the table or its metatable cannot be changed.

## Errors

| When | What happens |
| --- | --- |
| `Table` is not a table | Not documented. An error is usual. |

## How to build it

```cpp
static int isprotected(lua_State* L)
{
    luaL_checktype(L, 1, LUA_TTABLE);
    lua_pushboolean(L, luaL_getmetafield(L, 1, "__metatable"));
    return 1;
}
```

`luaL_getmetafield` reads the field raw and returns 0 when there is no metatable or no such field.

**Common mistakes**

- `getmetatable(Table) ~= nil`. It is also true for an open metatable.
- `lua_toboolean` on the field. It misses a lock with the value `false`.
- A test of the `readonly` byte.

## What finalUNC checks

finalUNC locks a table with `setmetatable` of a game script. Your own `setmetatable` does not see that call, so the function must read the real metatable.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"isprotected"}}
```

**Core checks (3)**

<details>
<summary>true for a locked metatable</summary>

**Expected:** a table whose metatable has a \_\_metatable field gives exactly true, for a string and for a table as the field

**How to fix:** Get the metatable with lua\_getmetatable and read the field with lua\_rawgetfield. The Luau global getmetatable gives the value of the field, so it cannot show whether the metatable is locked

</details>
<details>
<summary>sees a lock that the game set</summary>

**Expected:** after setmetatable of a game script, a locked table gives exactly true and an open one gives exactly false

**How to fix:** Read the metatable pointer of the object. A list of the tables that your own setmetatable got does not have those of the game

</details>
<details>
<summary>false without a lock</summary>

**Expected:** a plain table and a table with an open metatable both give exactly false

**How to fix:** Push false, not nil, when there is no metatable or no \_\_metatable field. A metatable alone is not a lock

</details>

**Edge cases (1)**

<details>
<summary>ignores the read-only state</summary>

**Expected:** a frozen table without a \_\_metatable field gives exactly false

**How to fix:** Do not look at the readonly byte of the LuaTable. isreadonly answers that question

</details>
<!-- checks:end -->

## See also

- [`getrawmetatable`](getrawmetatable.md): gives the metatable, also when it is locked
- [`hasmetatable`](hasmetatable.md): asks for any metatable
- [`isreadonly`](isreadonly.md): asks if the table can be changed
- Lynx docs: <https://getlynx.gg/docs/api/metatables>
