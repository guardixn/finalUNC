# debug.getconstants

Returns the constants of a Luau function: the strings and numbers that its code uses. Scripts use them to recognize a function after an update, or to find an index for `debug.setconstant`.

**Standard** | Debug | Also: `getconstants`

## Syntax

```luau
debug.getconstants(Target: (...any) -> ...any | number): {[number]: any}
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | A Luau function, or a level of the call stack. Level 1 is the function that makes the call. Some executors also accept a `ProtoProxy`, the value that `debug.getproto` gives there. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Constants` | {[number]: any} | A new table. Key `i` holds constant `i`: a number, a string, a boolean or nothing. |

## Behavior

- A constant that cannot be shown leaves a hole, and the later ones keep their index. These are imports (saved globals such as `string.split`), closures and table templates.
- Equal constants of one function are one entry.
- Small whole numbers, `true`, `false` and `nil` are often inside the instruction, so they are not in the table.
- Executors differ for vector constants: a hole or the vector.

> [!TIP]
> Find a constant by its value and not by a fixed index, because the index depends on the optimization level. Read the table with `for ... in`. `#` and `table.find` can stop at a hole.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function | The function raises an error. |
| `Target` is not a function and not a level | An error is usual. No document gives a rule. |

## Example

```luau
local function Open(Name)
    return Name .. " is open"
end

for Index, Value in debug.getconstants(Open) do
    print(Index, Value) --> 1  is open
end

print((pcall(debug.getconstants, math.abs))) --> false
```

## Notes for executor developers

1. Check `isC` and raise an error for a C function.
2. If your version of Luau has lazy protos, build the proto first.
3. For each `i` below `sizek`, push `k[i]` if it is a number, string or boolean, and store it with `lua_rawseti(L, -2, i + 1)`.

**Common mistakes**

- Adding the values to the end of a list. The later indexes move down.
- Stopping at the first constant that you cannot show.
- `lua_pushstring`. It cuts a string at the first zero byte.
- Showing an import. `luau_load` stores the value of the import in its slot when the environment is safe, so the slot can hold a function of the game.
- Giving out closures and table templates. A script could run a closure that the loader made, or change each table that the function makes later.

## What finalUNC checks

In the finalUNC lobby, the server puts ten game functions with ten words in a random order, and only the server knows the order. So a function that knows only your own scripts cannot pass there. In other games, the check looks for the text of a function in the default camera scripts of Roblox.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns every constant at its index | Core | a function with two strings and one number gives exactly these three values at indexes 1, 2 and 3 | Copy k[0] to k[sizek - 1] of the Proto to the indexes 1 to sizek |
| reads the text of a game function | Core | in the finalUNC lobby, the constants of ten game functions give the ten words that the server put there. In other games, a default function of Roblox gives its text | Decode the k array of a Proto that Roblox loaded. If your own scripts work and this check fails, the executor loads its scripts with another encoding or leaves lazy protos of the game unbuilt |
| C function raises an error | Core | debug.getconstants(math.abs) raises an error | Check isC first and raise an error. A C closure has no Proto, so l.p is a wrong pointer |
| hidden constants do not stop the list | Strict | the strings and numbers after a closure, a table template and an import are in the list, at each optimization level | Continue after a constant that you cannot show. Do not stop at the first nil |
| indexes match debug.getconstant | Strict | entry i is the same value as debug.getconstant(Function, i), also after a hidden constant | Use lua_rawseti(L, -2, i + 1) with the real index. A list made with table.insert moves the later entries down |
| keeps zero bytes | Strict | a constant with a zero byte in the middle has its full length | Push the TValue itself, or use lua_pushlstring with ts->len. lua_pushstring stops at the first zero byte |
| hides closures and templates | Strict | each value is a number, a string, a boolean or a vector | Leave a hole for function and table constants. A script could run a closure that the loader made, or change a table template |
| hides imports | Strict | a function that uses math.floor and one text has only the strings math, floor and the text, and a function of the game has no function in the list | Leave a hole for each import. Its slot in k holds the packed ids of the names before Luau resolves it, and the function after that. Find these slots through the GETIMPORT instructions, because a packed id looks like a number |
| shows a boolean constant | Strict | a function that returns Value or true has the constant true | Add LUA_TBOOLEAN to the types that you push. Luau keeps true in k when an instruction such as ORK uses it |
| function without constants gives an empty table | Strict | a function that only returns a captured variable has no constants | Return a new empty table when sizek is 0. Do not return nil and do not add upvalues to the list |
| accepts a stack level | Strict | level 1 gives the constants of the function that makes the call | If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function |
| handles a large function | Strict | a function with 1000 different strings gives each of them one time | Use sizek as the limit. Do not use a fixed buffer, and do not cut the list at 255 entries |
| bad target gives no result | Strict | nil and a table as target each give an error or nil | Check the type of argument 1 before you read a closure from it. Accept a function or a number, and call luaL_typeerror for other types |
<!-- checks:end -->

## See also

- [`debug.getconstant`](debug.getconstant.md): one constant
- [`debug.setconstant`](debug.setconstant.md): changes one
- [`filtergc`](../Environment/filtergc.md): finds a function by its constants
- sUNC: <https://docs.sunc.su/Debug/getconstants/>
