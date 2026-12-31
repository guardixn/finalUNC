# setrawmetatable

Replaces the metatable of a value, even when a `__metatable` field locks it. Scripts use it to give new behavior to an object that `setmetatable` refuses.

**Standard** | [Metatable](../README.md#metatable) | Also named `debug.setmetatable`

## Syntax

```luau
setrawmetatable<T>(Object: T, Metatable: {[any]: any}): T
```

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

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"setrawmetatable"}}
```

**Core checks (5)**

<details>
<summary>replaces a locked metatable of a table</summary>

**Expected:** the table uses the new metatable, although the old one has a \_\_metatable field

**How to fix:** Call lua\_settop(L, 2) and lua\_setmetatable(L, 1). The Luau global setmetatable refuses a table with a \_\_metatable field

</details>
<details>
<summary>replaces a metatable that the game locked</summary>

**Expected:** after setmetatable of a game script with a lock, the table uses the new metatable

**How to fix:** Write the metatable pointer of the object. A list of the metatables that your own setmetatable got does not have those of the game

</details>
<details>
<summary>sets the metatable of a userdata</summary>

**Expected:** a userdata from newproxy(false) gets a \_\_call metamethod and can be called

**How to fix:** Accept LUA\_TUSERDATA. The Luau global setmetatable accepts only tables, but lua\_setmetatable also writes the metatable pointer of a Udata

</details>
<details>
<summary>uses the given table and not a copy</summary>

**Expected:** a change to the metatable after the call changes how the object behaves

**How to fix:** Store the pointer of the given table. Do not clone it, and do not merge its fields into the old metatable

</details>
<details>
<summary>the game reads a value from the new metatable</summary>

**Expected:** in the finalUNC lobby, a table of a game script with a locked metatable gets a new one with a random text, and the game script reads this text

**How to fix:** Write the metatable pointer of the object in argument 1 with lua\_setmetatable. Do not look at \_\_metatable, which only setmetatable respects

</details>

**Edge cases (4)**

<details>
<summary>returns the same object</summary>

**Expected:** the result is the first argument, for a table and for a userdata

**How to fix:** Finish with lua\_settop(L, 1) and return 1. Scripts use the result directly, so no result or a boolean breaks them

</details>
<details>
<summary>keeps the lock of the new metatable</summary>

**Expected:** getmetatable returns the \_\_metatable field of the new metatable

**How to fix:** Do not remove or skip the \_\_metatable field of the given table. It is a normal field that getmetatable reads later

</details>
<details>
<summary>nil removes the metatable or is refused</summary>

**Expected:** the metatable is gone, or the call raises an error and the old metatable stays

**How to fix:** Accept nil and pass it to lua\_setmetatable, which clears the pointer. If you refuse nil, raise an error before you change the object

</details>
<details>
<summary>sets the metatable of strings</summary>

**Expected:** a string uses the new \_\_index, and the old metatable can be restored

**How to fix:** lua\_setmetatable stores the metatable of a string in L-\>global-\>mt\[LUA\_TSTRING\]. Accept every type of value

</details>
<!-- checks:end -->

## See also

- [`getrawmetatable`](getrawmetatable.md): reads the metatable, so you can restore it
- [`setreadonly`](setreadonly.md): needed if the object is frozen
- sUNC: <https://docs.sunc.su/Metatable/setrawmetatable/>
