# hasmetatable

Says whether a value has a metatable, also when that metatable is locked. With the normal `getmetatable`, a lock of `false` looks like no metatable at all.

**Optional** | [Metatable](../README.md#metatable)

## Syntax

```luau
hasmetatable(Target: any): boolean
```

## Example

```luau
print(hasmetatable({})) --> false
print(hasmetatable(setmetatable({}, {}))) --> true
print(hasmetatable(setmetatable({}, {__metatable = false}))) --> true
print(hasmetatable(game)) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | any | The value to check. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Exists` | boolean | `true` if the value has a metatable. |

## Behavior

- An empty metatable counts.
- Each Instance has one, so `hasmetatable(game)` is `true`.
- `newproxy(false)` makes a userdata without a metatable, and `newproxy(true)` makes one with it.

## How to build it

`lua_pushboolean(L, lua_getmetatable(L, 1))` is nearly the full function. Call `luaL_checkany(L, 1)` before it.

**Common mistakes**

- `if getmetatable(Target) then` in Luau. It is wrong for `__metatable = false`, because `getmetatable` returns this `false`.
- Leaving the metatable on the stack and returning it. The caller asked for a boolean, and a locked metatable should not leak by accident.

## What finalUNC checks

finalUNC locks a table with `setmetatable` of a game script. Your own `setmetatable` does not see that call, so the function must read the real metatable.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"hasmetatable"}}
```

**Core checks (2)**

<details>
<summary>separates tables with and without a metatable</summary>

**Expected:** a plain table gives exactly false, and a table with an empty metatable gives exactly true

**How to fix:** Push the result of lua\_getmetatable(L, 1) as a boolean. It is 1 for each metatable, also for an empty one

</details>
<details>
<summary>sees a metatable that the game set</summary>

**Expected:** after setmetatable of a game script, the table gives exactly true

**How to fix:** Read the metatable pointer of the object. A list of the tables that your own setmetatable got does not have those of the game

</details>

**Edge cases (2)**

<details>
<summary>ignores the lock</summary>

**Expected:** a metatable with \_\_metatable = false is still a metatable, so the result is true

**How to fix:** Do not build this on the global getmetatable. It returns the \_\_metatable field, and the value false then looks like no metatable

</details>
<details>
<summary>works for a userdata</summary>

**Expected:** game and newproxy(true) give true, and newproxy(false) gives false

**How to fix:** Read the metatable pointer of the Udata with lua\_getmetatable. Do not return true for each userdata, because newproxy(false) has no metatable

</details>
<!-- checks:end -->

## See also

- [`getrawmetatable`](getrawmetatable.md): gives the metatable
- [`hasmetafield`](hasmetafield.md): asks for one field
- [`isprotected`](isprotected.md): asks if the metatable is locked
- Real docs: <https://docs.projectreal.gg/en/reference/metatables/hasmetatable>
