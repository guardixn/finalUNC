# hasmetafield

Says whether the metatable of a value has a field, such as `__namecall`. Scripts use it to check an object before they hook it.

**Optional** | [Metatable](../README.md#metatable)

## Syntax

```luau
hasmetafield(Target: any, Field: string): boolean
```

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

## How to build it

1. Get the metatable with `lua_getmetatable(L, 1)`. If the result is 0, push `false` and stop.
2. Push the name and call `lua_rawget(L, -2)`.
3. Push `!lua_isnil(L, -1)` as a boolean.

**Common mistakes**

- `lua_toboolean` as the test. It reports a field with `false` as missing.
- Returning the field. A script that compares the result with `true` then fails.

## What finalUNC checks

finalUNC locks a table with `setmetatable` of a game script. Your own `setmetatable` does not see that call, so the function must read the real metatable. The finalUNC lobby also has a table that was locked before the executor started, so a hook on `setmetatable` does not know it either.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"hasmetafield"}}
```

**Core checks (4)**

<details>
<summary>separates existing and missing fields</summary>

**Expected:** a locked metatable with \_\_index gives exactly true for \_\_index and exactly false for \_\_newindex

**How to fix:** Read the field with lua\_getmetatable and lua\_rawget, then push !lua\_isnil(L, -1) with lua\_pushboolean. Do not return the field itself

</details>
<details>
<summary>reads a metatable that the game locked</summary>

**Expected:** after setmetatable of a game script, a field with a random name gives true, and another random name gives false

**How to fix:** Read the metatable pointer of the object. A list of the metatables that your own setmetatable got does not have those of the game

</details>
<details>
<summary>reads a metatable that is older than the executor</summary>

**Expected:** in the finalUNC lobby, a table that the game locked at its start has \_\_index and has no field with a random name

**How to fix:** Read the metatable pointer of the object. A hook on setmetatable starts too late for this table

</details>
<details>
<summary>false without a metatable</summary>

**Expected:** a plain table gives exactly false, without an error

**How to fix:** Push false when lua\_getmetatable returns 0. In that case the stack has no metatable, so lua\_rawget reads from the wrong index

</details>

**Edge cases (3)**

<details>
<summary>a field with the value false exists</summary>

**Expected:** the metatable {Flag = false} gives true for Flag

**How to fix:** Compare the type with LUA\_TNIL. lua\_toboolean gives 0 for a field that holds false, and the field looks missing

</details>
<details>
<summary>inherited fields do not count</summary>

**Expected:** a field that only the \_\_index of the metatable could give is missing

**How to fix:** Use lua\_rawget. lua\_getfield finds the field through the \_\_index of the metatable, but Luau never uses such a field as a metamethod

</details>
<details>
<summary>works for game</summary>

**Expected:** game has \_\_namecall and has no field with a random name

**How to fix:** Accept a userdata as argument 1, and read its own metatable. A constant true for each Instance is wrong too

</details>
<!-- checks:end -->

## See also

- [`getmetafield`](getmetafield.md): gives the value of the field
- [`hasmetatable`](hasmetatable.md): asks for the metatable and not for a field
- [`hookmetamethod`](../Closures/hookmetamethod.md): replaces a metamethod
- Real docs: <https://docs.projectreal.gg/en/reference/metatables/hasmetafield>
