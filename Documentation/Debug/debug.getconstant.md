# debug.getconstant

Returns one constant of a Luau function. It is the quick check that an index still holds the text that your script wants to change.

**Standard** | [Debug](../README.md#debug) | Also named `getconstant`

## Syntax

```luau
debug.getconstant(Target: (...any) -> ...any | number, Index: number): any
```

## Example

```luau
local function Open(Name)
    return Name .. " is open"
end

print(debug.getconstant(Open, 1)) -->  is open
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
| The index is the first one after the end | `nil` in sUNC. UNC, Athena, Lynx and Real raise an error. |
| The index can never exist, such as 0 or 2^56 | An error |
| The stack level is 0 or does not exist | An error |
| `Target` is another type | An error is usual. No document gives a rule. |

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.getconstant"}}
```

**Core checks (3)**

<details>
<summary>reads the constant at the index</summary>

**Expected:** indexes 1, 2 and 3 give the first string, the second string and the number

**How to fix:** Read k\[index - 1\] of the Proto. The index starts at 1

</details>
<details>
<summary>reads the text of a game function</summary>

**Expected:** in the finalUNC lobby, the constants of ten game functions give the ten words that the server put there. In other games, a default function of Roblox gives its text

**How to fix:** Decode the k array of a Proto that Roblox loaded. If your own scripts work and this check fails, the executor loads its scripts with another encoding or leaves lazy protos of the game unbuilt

</details>
<details>
<summary>C function raises an error</summary>

**Expected:** debug.getconstant(math.abs, 1) raises an error

**How to fix:** Check isC first and raise an error. A C closure has no Proto, so l.p is a wrong pointer

</details>

**Edge cases (8)**

<details>
<summary>an impossible index or level raises an error</summary>

**Expected:** index 0 and 2^56, and the stack levels 0 and 2^60, each raise an error

**How to fix:** Read the number with luaL\_checknumber and compare it before you cast it. 2^56 becomes 0 as an int, and then a test for a large index lets it through. Level 0 is debug.getconstant itself, a C function

</details>
<details>
<summary>index out of range gives no value</summary>

**Expected:** the index after the last one and index 0 each give nil (sUNC) or an error (UNC)

**How to fix:** Subtract 1 and compare with sizek as unsigned numbers. This stops 0, negative and large indexes with one test

</details>
<details>
<summary>hidden constant gives nil</summary>

**Expected:** each slot up to the last constant can be read, and a closure, an import or a table template gives nil

**How to fix:** Push nil for each constant that is not a number, string, boolean or nil. The slot exists, so an error is wrong

</details>
<details>
<summary>hides imports</summary>

**Expected:** a function that uses math.floor and one text gives only the strings math, floor and the text, and a function of the game gives no function

**How to fix:** Push nil for an import. luau\_load stores the value that the import has at load time in its slot of k, so check the type of each constant before you show it. Never show the packed id from the GETIMPORT instruction, because it looks like a number

</details>
<details>
<summary>hidden constants keep their index</summary>

**Expected:** the strings after a closure constant are at the same index as in the compiled function

**How to fix:** Index the k array directly. Do not index a list from which you removed the hidden constants

</details>
<details>
<summary>keeps zero bytes</summary>

**Expected:** a constant with a zero byte in the middle has its full length

**How to fix:** Push the TValue itself, or use lua\_pushlstring with ts-\>len. lua\_pushstring stops at the first zero byte

</details>
<details>
<summary>accepts a stack level</summary>

**Expected:** level 1 reads the constants of the function that makes the call

**How to fix:** If the argument is a number, take the closure of L-\>ci - level. Level 0 is your own C function

</details>
<details>
<summary>bad target gives no result</summary>

**Expected:** nil and a table as target each give an error or nil

**How to fix:** Check the type of argument 1 before you read a closure from it. Accept a function or a number, and call luaL\_typeerror for other types

</details>
<!-- checks:end -->

## See also

- [`debug.getconstants`](debug.getconstants.md): all constants
- [`debug.setconstant`](debug.setconstant.md): changes the constant
- sUNC: <https://docs.sunc.io/Debug/getconstant/>
