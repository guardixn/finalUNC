# hasmetafield

Says whether the metatable of a value has a field, such as `__namecall`. Scripts use it to check an object before they hook it.

**Optional** | Metatable

## Syntax

```luau
hasmetafield(Target: any, Field: string): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | any | The value whose metatable is searched. |
| `Field` | string | The name of the field. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Exists` | boolean | `true` if the field is there and is not `nil`. |

## Behavior

- A field with the value `false` counts as present.
- Only the metatable itself is searched, not what it inherits. Luau looks up metamethods in the same way.
- A value without a metatable gives `false`.
- `__metatable` does not hide anything from this function.

## Errors

An error for a name that is not a string is the usual result. No other error is documented.

## Example

```luau
local Counter = setmetatable({}, {
    __metatable = "locked",
    __call = function()
        return "counted"
    end
})

print(hasmetafield(Counter, "__call")) --> true
print(hasmetafield(Counter, "__index")) --> false
print(hasmetafield(game, "__namecall")) --> true
```

## Notes for executor developers

1. Get the metatable with `lua_getmetatable(L, 1)`. If the result is 0, push `false` and stop.
2. Push the name and call `lua_rawget(L, -2)`.
3. Push `!lua_isnil(L, -1)` as a boolean.

**Common mistakes**

- `lua_toboolean` as the test. It reports a field with `false` as missing.
- Returning the field. A script that compares the result with `true` then fails.

## What finalUNC checks

finalUNC locks a table with `setmetatable` of a game script. Your own `setmetatable` does not see that call, so the function must read the real metatable. The finalUNC lobby also has a table that was locked before the executor started, so a hook on `setmetatable` does not know it either.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| separates existing and missing fields | Core | a locked metatable with __index gives exactly true for __index and exactly false for __newindex | Read the field with lua_getmetatable and lua_rawget, then push !lua_isnil(L, -1) with lua_pushboolean. Do not return the field itself |
| reads a metatable that the game locked | Core | after setmetatable of a game script, a field with a random name gives true, and another random name gives false | Read the metatable pointer of the object. A list of the metatables that your own setmetatable got does not have those of the game |
| reads a metatable that is older than the executor | Core | in the finalUNC lobby, a table that the game locked at its start has __index and has no field with a random name | Read the metatable pointer of the object. A hook on setmetatable starts too late for this table |
| false without a metatable | Core | a plain table gives exactly false, without an error | Push false when lua_getmetatable returns 0. In that case the stack has no metatable, so lua_rawget reads from the wrong index |
| a field with the value false exists | Strict | the metatable {Flag = false} gives true for Flag | Compare the type with LUA_TNIL. lua_toboolean gives 0 for a field that holds false, and the field looks missing |
| inherited fields do not count | Strict | a field that only the __index of the metatable could give is missing | Use lua_rawget. lua_getfield finds the field through the __index of the metatable, but Luau never uses such a field as a metamethod |
| works for game | Strict | game has __namecall and has no field with a random name | Accept a userdata as argument 1, and read its own metatable. A constant true for each Instance is wrong too |
<!-- checks:end -->

## See also

- [`getmetafield`](getmetafield.md): gives the value of the field
- [`hasmetatable`](hasmetatable.md): asks for the metatable and not for a field
- [`hookmetamethod`](../Closures/hookmetamethod.md): replaces a metamethod
- Real docs: <https://docs.projectreal.gg/en/reference/metatables/hasmetafield>
