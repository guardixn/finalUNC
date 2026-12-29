# setrawmetatable

Replaces the metatable of a value, even when a `__metatable` field locks it. Scripts use it to give new behavior to an object that `setmetatable` refuses.

**Standard** | Metatable | Also: `debug.setmetatable`

## Syntax

```luau
setrawmetatable<T>(Object: T, Metatable: {[any]: any}): T
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | T | The value that gets the new metatable: a table, a userdata, or another type such as a string. |
| `Metatable` | {[any]: any} | The new metatable. Some executors also accept `nil`, which removes the metatable. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Object` | T | The same `Object` that you gave. |

## Behavior

- The `__metatable` field of the old metatable is ignored.
- The object uses the table that you give and not a copy, so later changes to that table have an effect.
- The new metatable can have its own `__metatable` field. `getmetatable` then returns that value.
- For a table or a userdata, only that one object changes.
- Executors differ in the result. sUNC, Lynx and Athena return the object. UNC, Volcano and Wave document no result, Synapse X returned a boolean, and Synapse V3 returned the old metatable. One check wants the object, as sUNC says.

> [!WARNING]
> Strings share one metatable in the whole Luau state. If you change it, restore the old one before the next yield.

## Errors

| When | What happens |
| --- | --- |
| `Object` is a read-only table | The Luau VM raises an error. |
| `Metatable` is `nil` | The metatable is removed, or an error in executors that need a table. |

## Example

```luau
local Object = setmetatable({}, {__metatable = "locked"})

print((pcall(setmetatable, Object, {}))) --> false

local Result = setrawmetatable(Object, {
    __index = {
        Answer = 7
    }
})

print(Object.Answer) --> 7
print(Result == Object) --> true
```

## Notes for executor developers

```cpp
static int setrawmetatable(lua_State* L)
{
    luaL_checkany(L, 1);
    luaL_argexpected(L, lua_istable(L, 2) || lua_isnil(L, 2), 2, "table or nil");
    lua_settop(L, 2);
    lua_setmetatable(L, 1);
    return 1;
}
```

`lua_setmetatable` takes the metatable off the stack, so the object is on top and becomes the result.

**Common mistakes**

- An alias for the Luau global `setmetatable`. It refuses a locked table and each userdata.
- Writing the metatable pointer yourself. `lua_setmetatable` also runs the write barrier. Without it, the collector can free a metatable that is still in use.
- No check of argument 2. The VM reads a metatable without a type check, so a number there corrupts memory.
- Copying the new fields into the old metatable. Other objects that share it change too.

## What finalUNC checks

finalUNC locks a table with `setmetatable` of a game script. Your own `setmetatable` does not see that call, so the function must read the real metatable.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| replaces a locked metatable of a table | Core | the table uses the new metatable, although the old one has a __metatable field | Call lua_settop(L, 2) and lua_setmetatable(L, 1). The Luau global setmetatable refuses a table with a __metatable field |
| replaces a metatable that the game locked | Core | after setmetatable of a game script with a lock, the table uses the new metatable | Write the metatable pointer of the object. A list of the metatables that your own setmetatable got does not have those of the game |
| sets the metatable of a userdata | Core | a userdata from newproxy(false) gets a __call metamethod and can be called | Accept LUA_TUSERDATA. The Luau global setmetatable accepts only tables, but lua_setmetatable also writes the metatable pointer of a Udata |
| uses the given table and not a copy | Core | a change to the metatable after the call changes how the object behaves | Store the pointer of the given table. Do not clone it, and do not merge its fields into the old metatable |
| returns the same object | Strict | the result is the first argument, for a table and for a userdata | Finish with lua_settop(L, 1) and return 1. Scripts use the result directly, so no result or a boolean breaks them |
| keeps the lock of the new metatable | Strict | getmetatable returns the __metatable field of the new metatable | Do not remove or skip the __metatable field of the given table. It is a normal field that getmetatable reads later |
| nil removes the metatable or is refused | Strict | the metatable is gone, or the call raises an error and the old metatable stays | Accept nil and pass it to lua_setmetatable, which clears the pointer. If you refuse nil, raise an error before you change the object |
| sets the metatable of strings | Strict | a string uses the new __index, and the old metatable can be restored | lua_setmetatable stores the metatable of a string in L->global->mt[LUA_TSTRING]. Accept every type of value |
<!-- checks:end -->

## See also

- [`getrawmetatable`](getrawmetatable.md): reads the metatable, so you can restore it
- [`setreadonly`](setreadonly.md): needed if the object is frozen
- sUNC: <https://docs.sunc.su/Metatable/setrawmetatable/>
