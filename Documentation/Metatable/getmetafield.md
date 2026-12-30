# getmetafield

Reads one field of a metatable, such as `__index`, without giving you the whole metatable. Use it when you want a single metamethod of a locked object.

**Optional** | [Metatable](../README.md#metatable)

## Syntax

```luau
getmetafield(Target: any, Field: string): any
```

## Example

```luau
local Door = setmetatable({}, {
    __metatable = "locked",
    __index = {
        Color = "red"
    }
})

print(getmetatable(Door)) --> locked
print(getmetafield(Door, "__index").Color) --> red
print(getmetafield(Door, "__newindex")) --> nil
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | any | The value whose metatable is read. A table, an Instance and a userdata all work. |
| `Field` | string | The name of the field, such as `__namecall`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Value` | any | The field as it is stored, or `nil` if there is no metatable or no such field. |

## Behavior

- The lock does not matter. `__metatable` is a normal field here, and you can read it too.
- The read is raw. If the metatable has a metatable of its own, that one is not asked.
- The metamethod does not run. You get the function itself.
- `false` is a value, so a field that holds `false` gives `false`.

## Errors

A name that is not a string is a mistake of the caller, and an error is the usual result. A missing metatable is not an error.

## How to build it

Luau has almost the same function in its C library: `luaL_getmetafield`. It reads the field raw and pushes nothing when the field is missing.

```cpp
static int getmetafield(lua_State* L)
{
    luaL_checkany(L, 1);
    luaL_checktype(L, 2, LUA_TSTRING);
    if (!lua_getmetatable(L, 1))
    {
        lua_pushnil(L);
        return 1;
    }
    lua_pushvalue(L, 2);
    lua_rawget(L, -2);
    return 1;
}
```

**Common mistakes**

- Building it on the global `getmetatable`, which stops at the lock.
- `lua_getfield` in place of a raw read. It follows the `__index` of the metatable.
- Returning the argument when there is no metatable, because nothing was pushed.

## What finalUNC checks

finalUNC locks a table with `setmetatable` of a game script. Your own `setmetatable` does not see that call, so the function must read the real metatable. The finalUNC lobby also has a table that was locked before the executor started, so a hook on `setmetatable` does not know it either.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getmetafield"}}
```

**Core checks (4)**

<details>
<summary>gives the field of a locked metatable</summary>

**Expected:** the result for \_\_index is the same function that the metatable holds

**How to fix:** Call lua\_getmetatable(L, 1), push the name and call lua\_rawget(L, -2). The Luau global getmetatable returns the lock and not the metatable

</details>
<details>
<summary>reads a metatable that the game locked</summary>

**Expected:** after setmetatable of a game script, a field with a random name gives its value

**How to fix:** Read the metatable pointer of the object. A list of the metatables that your own setmetatable got does not have those of the game

</details>
<details>
<summary>reads a metatable that is older than the executor</summary>

**Expected:** in the finalUNC lobby, \_\_index of a table that the game locked at its start gives the real table: a new key in it is at once a key of the object

**How to fix:** Read the metatable pointer of the object. A hook on setmetatable starts too late for this table

</details>
<details>
<summary>gives nil for a field that is not there</summary>

**Expected:** a metatable without \_\_newindex, and a table without a metatable, both give nil

**How to fix:** lua\_getmetatable returns 0 and pushes nothing when there is no metatable. Push nil in that case, or the caller gets its own argument back

</details>

**Edge cases (3)**

<details>
<summary>keeps the value false</summary>

**Expected:** a field with the value false gives false and not nil

**How to fix:** Push the value as it is. A test with lua\_toboolean treats false like a missing field

</details>
<details>
<summary>runs no metamethod</summary>

**Expected:** a metatable that has its own \_\_index is not asked for a missing field, so the result is nil

**How to fix:** Read the field with lua\_rawget. lua\_getfield follows the \_\_index of the metatable itself and runs code of the script

</details>
<details>
<summary>reads the metatable of game</summary>

**Expected:** \_\_index of game is a function of the engine, and it gives the Workspace

**How to fix:** Accept a userdata. luaL\_checktype(L, 1, LUA\_TTABLE) refuses each Instance, although a Udata has a metatable pointer too

</details>
<!-- checks:end -->

## See also

- [`hasmetafield`](hasmetafield.md): only asks if the field is there
- [`getrawmetatable`](getrawmetatable.md): the whole metatable, which you can also change
- Real docs: <https://docs.projectreal.gg/en/reference/metatables/getmetafield>
