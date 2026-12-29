# debug.getconstant

Returns one constant of a Luau function. It is the quick check that an index still holds the text that your script wants to change.

**Standard** | Debug | Also: `getconstant`

## Syntax

```luau
debug.getconstant(Target: (...any) -> ...any | number, Index: number): any
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | A Luau function, or a level of the call stack. Level 1 is the function that makes the call. Some executors also accept a `ProtoProxy`, the value that `debug.getproto` gives there. |
| `Index` | number | The index of the constant. It starts at 1 and is the same as in `debug.getconstants`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Constant` | any | The number, string or boolean at the index. `nil` for a constant that cannot be shown: an import, a closure or a table template. |

## Behavior

- The index depends on the optimization level of the compiler. Use `debug.getconstants` to find it.
- A hidden constant is not an error, because its slot exists.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function | The function raises an error. |
| The index is past the end | `nil` in sUNC. UNC, Athena, Lynx and Real raise an error. |
| `Target` is not a function and not a level | An error is usual. No document gives a rule. |

## Example

```luau
local function Open(Name)
    return Name .. " is open"
end

print(debug.getconstant(Open, 1)) -->  is open
```

## Notes for executor developers

1. Check `isC` and raise an error for a C function.
2. Subtract 1 from the index and compare it with `sizek` as an unsigned number. This one test stops 0, negative and large indexes.
3. Push `k[Index - 1]`, or `nil` for a type that you do not show.

**Common mistakes**

- No range test. The function reads memory after the array.
- An index into a list from which the hidden constants were removed.
- An error for a hidden constant.

## What finalUNC checks

In the finalUNC lobby, the server puts ten game functions with ten words in a random order, and only the server knows the order. So a function that knows only your own scripts cannot pass there. In other games, the check looks for the text of a function in the default camera scripts of Roblox.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| reads the constant at the index | Core | indexes 1, 2 and 3 give the first string, the second string and the number | Read k[index - 1] of the Proto. The index starts at 1 |
| reads the text of a game function | Core | in the finalUNC lobby, the constants of ten game functions give the ten words that the server put there. In other games, a default function of Roblox gives its text | Decode the k array of a Proto that Roblox loaded. If your own scripts work and this check fails, the executor loads its scripts with another encoding or leaves lazy protos of the game unbuilt |
| C function raises an error | Core | debug.getconstant(math.abs, 1) raises an error | Check isC first and raise an error. A C closure has no Proto, so l.p is a wrong pointer |
| index out of range gives no value | Strict | the index after the last one and index 0 each give nil (sUNC) or an error (UNC) | Subtract 1 and compare with sizek as unsigned numbers. This stops 0, negative and large indexes with one test |
| hidden constant gives nil | Strict | each slot up to the last constant can be read, and a closure, an import or a table template gives nil | Push nil for each constant that is not a number, string, boolean or nil. The slot exists, so an error is wrong |
| hides imports | Strict | a function that uses math.floor and one text gives only the strings math, floor and the text, and a function of the game gives no function | Push nil for an import. luau_load stores the value that the import has at load time in its slot of k, so check the type of each constant before you show it. Never show the packed id from the GETIMPORT instruction, because it looks like a number |
| hidden constants keep their index | Strict | the strings after a closure constant are at the same index as in the compiled function | Index the k array directly. Do not index a list from which you removed the hidden constants |
| keeps zero bytes | Strict | a constant with a zero byte in the middle has its full length | Push the TValue itself, or use lua_pushlstring with ts->len. lua_pushstring stops at the first zero byte |
| accepts a stack level | Strict | level 1 reads the constants of the function that makes the call | If the argument is a number, take the closure of L->ci - level. Level 0 is your own C function |
| bad target gives no result | Strict | nil and a table as target each give an error or nil | Check the type of argument 1 before you read a closure from it. Accept a function or a number, and call luaL_typeerror for other types |
<!-- checks:end -->

## See also

- [`debug.getconstants`](debug.getconstants.md): all constants
- [`debug.setconstant`](debug.setconstant.md): changes the constant
- sUNC: <https://docs.sunc.io/Debug/getconstant/>
