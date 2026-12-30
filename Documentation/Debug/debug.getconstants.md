# debug.getconstants

Returns the constants of a Luau function: the strings and numbers that its code uses. Scripts use them to recognize a function after an update, or to find an index for `debug.setconstant`.

**Standard** | [Debug](../README.md#debug) | Also named `getconstants`

## Syntax

```luau
debug.getconstants(Target: (...any) -> ...any | number): {[number]: any}
```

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
| The stack level is 0 or does not exist | An error |
| `Target` is another type | An error is usual. No document gives a rule. |

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.getconstants"}}
```

**Core checks (3)**

<details>
<summary>returns every constant at its index</summary>

**Expected:** a function with two strings and one number gives exactly these three values at indexes 1, 2 and 3

**How to fix:** Copy k\[0\] to k\[sizek - 1\] of the Proto to the indexes 1 to sizek

</details>
<details>
<summary>reads the text of a game function</summary>

**Expected:** in the finalUNC lobby, the constants of ten game functions give the ten words that the server put there. In other games, a default function of Roblox gives its text

**How to fix:** Decode the k array of a Proto that Roblox loaded. If your own scripts work and this check fails, the executor loads its scripts with another encoding or leaves lazy protos of the game unbuilt

</details>
<details>
<summary>C function raises an error</summary>

**Expected:** debug.getconstants(math.abs) raises an error

**How to fix:** Check isC first and raise an error. A C closure has no Proto, so l.p is a wrong pointer

</details>

**Edge cases (11)**

<details>
<summary>hidden constants do not stop the list</summary>

**Expected:** the strings and numbers after a closure, a table template and an import are in the list, at each optimization level

**How to fix:** Continue after a constant that you cannot show. Do not stop at the first nil

</details>
<details>
<summary>indexes match debug.getconstant</summary>

**Expected:** entry i is the same value as debug.getconstant(Function, i), also after a hidden constant

**How to fix:** Use lua\_rawseti(L, -2, i + 1) with the real index. A list made with table.insert moves the later entries down

</details>
<details>
<summary>keeps zero bytes</summary>

**Expected:** a constant with a zero byte in the middle has its full length

**How to fix:** Push the TValue itself, or use lua\_pushlstring with ts-\>len. lua\_pushstring stops at the first zero byte

</details>
<details>
<summary>hides closures and templates</summary>

**Expected:** each value is a number, a string, a boolean or a vector

**How to fix:** Leave a hole for function and table constants. A script could run a closure that the loader made, or change a table template

</details>
<details>
<summary>hides imports</summary>

**Expected:** a function that uses math.floor and one text has only the strings math, floor and the text, and a function of the game has no function in the list

**How to fix:** Leave a hole for each import. Its slot in k holds the packed ids of the names before Luau resolves it, and the function after that. Find these slots through the GETIMPORT instructions, because a packed id looks like a number

</details>
<details>
<summary>shows a boolean constant</summary>

**Expected:** a function that returns Value or true has the constant true

**How to fix:** Add LUA\_TBOOLEAN to the types that you push. Luau keeps true in k when an instruction such as ORK uses it

</details>
<details>
<summary>function without constants gives an empty table</summary>

**Expected:** a function that only returns a captured variable has no constants

**How to fix:** Return a new empty table when sizek is 0. Do not return nil and do not add upvalues to the list

</details>
<details>
<summary>accepts a stack level</summary>

**Expected:** level 1 gives the constants of the function that makes the call

**How to fix:** If the argument is a number, take the closure of L-\>ci - level. Level 0 is your own C function

</details>
<details>
<summary>handles a large function</summary>

**Expected:** a function with 1000 different strings gives each of them one time

**How to fix:** Use sizek as the limit. Do not use a fixed buffer, and do not cut the list at 255 entries

</details>
<details>
<summary>an impossible level raises an error</summary>

**Expected:** the stack levels 0, 1000 and 2^48 each raise an error

**How to fix:** Compare the number before you cast it to int, then call lua\_getinfo and raise an error when it returns 0. Level 0 is debug.getconstants itself, a C function

</details>
<details>
<summary>bad target gives no result</summary>

**Expected:** nil and a table as target each give an error or nil

**How to fix:** Check the type of argument 1 before you read a closure from it. Accept a function or a number, and call luaL\_typeerror for other types

</details>
<!-- checks:end -->

## See also

- [`debug.getconstant`](debug.getconstant.md): one constant
- [`debug.setconstant`](debug.setconstant.md): changes one
- [`filtergc`](../Environment/filtergc.md): finds a function by its constants
- sUNC: <https://docs.sunc.io/Debug/getconstants/>
