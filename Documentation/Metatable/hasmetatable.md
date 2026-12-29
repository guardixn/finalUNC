# hasmetatable

Says whether a value has a metatable, also when that metatable is locked. With the normal `getmetatable`, a lock of `false` looks like no metatable at all.

**Optional** | Metatable

## Syntax

```luau
hasmetatable(Target: any): boolean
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

## Errors

None is documented.

## Example

```luau
print(hasmetatable({})) --> false
print(hasmetatable(setmetatable({}, {}))) --> true
print(hasmetatable(setmetatable({}, {__metatable = false}))) --> true
print(hasmetatable(game)) --> true
```

## Notes for executor developers

`lua_pushboolean(L, lua_getmetatable(L, 1))` is nearly the full function. Call `luaL_checkany(L, 1)` before it.

**Common mistakes**

- `if getmetatable(Target) then` in Luau. It is wrong for `__metatable = false`, because `getmetatable` returns this `false`.
- Leaving the metatable on the stack and returning it. The caller asked for a boolean, and a locked metatable should not leak by accident.

## What finalUNC checks

finalUNC locks a table with `setmetatable` of a game script. Your own `setmetatable` does not see that call, so the function must read the real metatable.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| separates tables with and without a metatable | Core | a plain table gives exactly false, and a table with an empty metatable gives exactly true | Push the result of lua_getmetatable(L, 1) as a boolean. It is 1 for each metatable, also for an empty one |
| sees a metatable that the game set | Core | after setmetatable of a game script, the table gives exactly true | Read the metatable pointer of the object. A list of the tables that your own setmetatable got does not have those of the game |
| ignores the lock | Strict | a metatable with __metatable = false is still a metatable, so the result is true | Do not build this on the global getmetatable. It returns the __metatable field, and the value false then looks like no metatable |
| works for a userdata | Strict | game and newproxy(true) give true, and newproxy(false) gives false | Read the metatable pointer of the Udata with lua_getmetatable. Do not return true for each userdata, because newproxy(false) has no metatable |
<!-- checks:end -->

## See also

- [`getrawmetatable`](getrawmetatable.md): gives the metatable
- [`hasmetafield`](hasmetafield.md): asks for one field
- [`isprotected`](isprotected.md): asks if the metatable is locked
- Real docs: <https://docs.projectreal.gg/en/reference/metatables/hasmetatable>
