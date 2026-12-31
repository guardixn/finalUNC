# getrawmetatable

Returns the real metatable of a value, even when a `__metatable` field locks it. It is the first step of most hooks: get the metatable of `game`, unlock it, change a metamethod.

**Standard** | [Metatable](../README.md#metatable) | Also named `debug.getmetatable`

## Syntax

```luau
getrawmetatable(Object: any): {[any]: any}?
```

## Example

```luau
local Object = setmetatable({}, {
    __metatable = "locked",
    __index = {
        Answer = 42
    }
})

print(getmetatable(Object)) --> locked
print(getrawmetatable(Object).__index.Answer) --> 42
print(getrawmetatable({})) --> nil

local Index = getrawmetatable(game).__index

print(Index(game, "Workspace")) --> Workspace
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | any | A table or a userdata, such as an Instance. Other types give the metatable that all values of the type share. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Metatable` | {[any]: any}? | The metatable that the value uses now, or `nil` if it has none. |

## Behavior

- The result is the metatable itself, not a copy. If you change the result, you change how the object behaves.
- The `__metatable` field only locks the Luau globals `getmetatable` and `setmetatable`. This function ignores the field, also when its value is `false`.
- The lock stays. After the call, `getmetatable` still returns the value of `__metatable`.
- All strings share one metatable, so two different strings give the same table. Some executors refuse a string.
- The metatable of an Instance is read-only. Use `setreadonly` before you change it.
- The metamethods of `game` are normal functions. Many scripts save `__index` and `__newindex` and use them for each read and write.

> [!WARNING]
> All Instances share one metatable. A change to the metatable of `game` changes each Instance, for the scripts of the game too.

## Errors

No public page names an error. An executor can refuse a call without an argument, or a value that is not a table or a userdata.

## How to build it

The complete function is short:

```cpp
static int getrawmetatable(lua_State* L)
{
    luaL_checkany(L, 1);
    if (!lua_getmetatable(L, 1))
        lua_pushnil(L);
    return 1;
}
```

Do not mix up `lua_getmetatable` and `luaL_getmetatable`. The second one looks for a name in the registry.

**Common mistakes**

- An alias for the Luau global `getmetatable`. It returns the value of `__metatable`.
- No test of the result of `lua_getmetatable`. It pushes nothing if there is no metatable, so the function returns its own argument.
- A type check that accepts only tables. A `Udata` has a metatable pointer too.
- A copy that should hide changes. Hooks that write to the result then do nothing.

## What finalUNC checks

finalUNC locks a table with `setmetatable` of a game script. Your own `setmetatable` does not see that call, so the function must read the real metatable.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getrawmetatable"}}
```

**Core checks (8)**

<details>
<summary>returns the locked metatable of a table</summary>

**Expected:** the result is the real metatable, not the value of its \_\_metatable field

**How to fix:** Call lua\_getmetatable(L, 1). Do not forward to the Luau global getmetatable, because that global returns the \_\_metatable field

</details>
<details>
<summary>opens a metatable that the game locked</summary>

**Expected:** after setmetatable of a game script, the result is the real metatable, and a new \_\_index in it works at once

**How to fix:** Read the metatable pointer of the object. A list of the metatables that your own setmetatable got does not have those of the game

</details>
<details>
<summary>returns the locked metatable of a userdata</summary>

**Expected:** a userdata from newproxy(true) with a locked metatable gives its real metatable

**How to fix:** Check the argument with luaL\_checkany, not with luaL\_checktype(L, 1, LUA\_TTABLE). A Udata has its own metatable pointer, and lua\_getmetatable reads it

</details>
<details>
<summary>result is live and not a copy</summary>

**Expected:** a field that is added to the result changes how the object behaves

**How to fix:** Push the LuaTable that the object points to. A clone, or a table that filters the fields, loses every change that the caller makes

</details>
<details>
<summary>returns nil without a metatable</summary>

**Expected:** a plain table and newproxy(false) both give nil

**How to fix:** lua\_getmetatable returns 0 and pushes nothing when there is no metatable. Push nil in that case, or the function returns its own argument

</details>
<details>
<summary>returns the metatable of game</summary>

**Expected:** the result has the \_\_index function of the engine, and it gives the Workspace

**How to fix:** An Instance is a userdata with the locked metatable of the engine. Read its metatable pointer and return that table, not an empty one

</details>
<details>
<summary>metamethods of game work as functions</summary>

**Expected:** a direct call of \_\_index reads a property and gives a method, and a direct call of \_\_newindex writes a property

**How to fix:** Return the functions of the engine as they are. Aim and ESP scripts save \_\_index and \_\_newindex once and use them for each read and write, so a wrapper must accept each Instance and each key

</details>
<details>
<summary>the game reads a value from the changed metatable</summary>

**Expected:** in the finalUNC lobby, a new \_\_index in the locked metatable of a game table gives a random text, and the game script reads this text

**How to fix:** Return the metatable of the object itself. A change of a copy, or of a table that you made, never reaches the script of the game

</details>

**Edge cases (4)**

<details>
<summary>ignores a lock with the value false</summary>

**Expected:** \_\_metatable = false is only a lock, so the real metatable is returned

**How to fix:** Do not read the \_\_metatable field at all. Code that takes a false field as the result, or as a sign of no metatable, fails here

</details>
<details>
<summary>keeps the lock in place</summary>

**Expected:** getmetatable still returns the \_\_metatable value after the call

**How to fix:** Do not remove the \_\_metatable field to read the metatable. The C API function lua\_getmetatable does not look at that field

</details>
<details>
<summary>strings give their shared metatable or are refused</summary>

**Expected:** two different strings give the same table with the string functions, or the call raises an error

**How to fix:** Strings have no metatable pointer. lua\_getmetatable reads L-\>global-\>mt\[LUA\_TSTRING\] for them. If you accept only a table and a userdata, raise an error for a string and do not return nil

</details>
<details>
<summary>opens the metatables of other Roblox types</summary>

**Expected:** a signal and an Enum give a table with the field \_\_index or \_\_namecall, and all Instances share one metatable

**How to fix:** Read the metatable pointer of each userdata. Do not check if the argument is an Instance

</details>
<!-- checks:end -->

## See also

- [`setrawmetatable`](setrawmetatable.md): replaces the metatable
- [`isprotected`](isprotected.md): asks if the metatable is locked
- [`setreadonly`](setreadonly.md): unlocks it before a change
- [`hookmetamethod`](../Closures/hookmetamethod.md): does all steps of a hook in one call
- sUNC: <https://docs.sunc.su/Metatable/getrawmetatable/>
