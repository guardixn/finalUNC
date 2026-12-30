# debug.getproto

Returns a function that is defined inside another function. You can inspect the normal result but not run it. With the third argument, you get the real closures that the game uses.

**Standard** | [Debug](../README.md#debug) | Also named `getproto`

## Syntax

```luau
debug.getproto(Target: (...any) -> ...any | number, Index: number, Activated: boolean?): any
```

## Example

```luau
local function Outer(Value)
    local function Inner()
        return Value
    end

    return Inner
end

local Real = Outer("hi")
local List = debug.getproto(Outer, 1, true)

print(table.find(List, Real) ~= nil) --> true
print(debug.info(Real, "n")) --> Inner
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | A Luau function, or a level of the call stack. Level 1 is the function that makes the call. Some executors also accept a `ProtoProxy`, the value that `debug.getproto` gives there. |
| `Index` | number | The position of the inner function in the source. It starts at 1. |
| `Activated` | boolean? | If `true`, the result is a table of all living closures of this inner function. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Proto` | function or `ProtoProxy` | Without `Activated`: one inactive function. Volt, Potassium and Synapse V3 return a userdata of the type `ProtoProxy`. |
| `Closures` | {(...any) -> ...any} | With `Activated`: a list of functions. These are the objects that the game uses, so you can hook or call them. |

## Behavior

- Only direct children count. A function inside an inner function has its own parent.
- An inactive function keeps the name, the source and the line, so `debug.info` works on it. A call raises an error or returns nothing, as sUNC says. Athena and Velocity return a function that you can call, and one check notices that.
- The active list can have old closures that the collector did not remove yet, and closures that the loader made before the outer function ran.
- A `ProtoProxy` can have the field `CodeHash`, a number that is made from the instructions.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function | The function raises an error. |
| The index is the first one after the end | An error, also in the active mode |
| The index can never exist, or the function has no inner functions | An error, also in the active mode |

## How to build it

1. Compare the index with `sizep` as unsigned numbers and read `p[Index - 1]` of the `Proto`.
2. For the normal mode, return a closure with an empty body and the debug data of the proto, or a proxy userdata.
3. For the active mode, walk the heap with `luaM_visitgco` and take each living closure with `!isC && l.p == Proto`.
4. Let `getconstants`, `getprotos` and `debug.info` accept the value that you return.

> [!WARNING]
> Do not return a working closure from `luaF_newLclosure`. Its upvalues are empty, so the first `SETUPVAL` follows a wrong pointer.

**Common mistakes**

- Stopping at the first closure in the active mode.
- Making a new closure in the active mode. A hook on it changes nothing in the game.
- Comparing names or lines. Compare the Proto pointers.

## What finalUNC checks

In the finalUNC lobby, the server puts ten game functions with ten words in a random order, and only the server knows the order. So a function that knows only your own scripts cannot pass there. The words are in the inner functions, and the check reads them with `debug.info` and `getconstants`. The active mode needs no second function: each game function returns its word only when it gets its own inner function back. In other games, the check reads the inner function of `FlagUtil.getUserFlag`, a default script of Roblox.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.getproto"}}
```

**Core checks (5)**

<details>
<summary>returns the inner function at the index</summary>

**Expected:** index 1 gives a function or a ProtoProxy

**How to fix:** Read p\[index - 1\] of the Proto and return it as an inactive closure or as a proxy userdata

</details>
<details>
<summary>reads an inner function of the game</summary>

**Expected:** in the finalUNC lobby, the names or the constants of proto 1 of ten game functions have the ten words that the server put there. In other games, the inner function of a default function of Roblox has its text

**How to fix:** Read p and sizep of a Proto that Roblox loaded. If the function has a lazy proto, build it first. Let debug.info and getconstants accept the value that you return

</details>
<details>
<summary>active mode finds the closures of the game</summary>

**Expected:** in the finalUNC lobby, ten game functions each give their word when they get their own inner function, and the server knows the ten words

**How to fix:** Walk the whole heap, not only the closures of your scripts. Luau keeps the closure of an inner function that captures nothing in the constants of the outer Proto, and each call uses it again

</details>
<details>
<summary>active mode finds the living closure</summary>

**Expected:** with true as third argument, the result is a table that contains the closure that the script holds

**How to fix:** Walk all objects of the garbage collector and collect each Luau closure whose l.p is this Proto. Do not create a new closure

</details>
<details>
<summary>C function raises an error</summary>

**Expected:** debug.getproto(math.abs, 1) raises an error

**How to fix:** Check isC first and raise an error. A C closure has no Proto, so l.p is a wrong pointer

</details>

**Edge cases (10)**

<details>
<summary>result has the constants of the inner function</summary>

**Expected:** getconstants of proto 1 has the text of the first inner function, and getconstants of proto 2 does not

**How to fix:** Keep the order of Proto.p, which is the order in the source. Let getconstants accept the value that getproto returns

</details>
<details>
<summary>inactive proto does not run</summary>

**Expected:** the result is not the living closure, and a call raises an error or does not give the result of the inner function

**How to fix:** Return a closure with an empty body or a proxy. A working closure has no valid upvalues, so an assignment to one follows a wrong pointer

</details>
<details>
<summary>false is the inactive mode</summary>

**Expected:** with false as third argument, the result is one proto and not a list

**How to fix:** Read argument 3 with lua\_toboolean. Do not test only if the argument is there

</details>
<details>
<summary>active mode finds each closure</summary>

**Expected:** two calls of the outer function give two closures, and the list contains both

**How to fix:** Do not stop at the first match when you walk the heap

</details>
<details>
<summary>active mode gives only closures of the proto</summary>

**Expected:** each entry is a function with the name of inner function 1, and inner function 2 is not in the list

**How to fix:** Compare the Proto pointers. Do not compare names, lines or bytecode

</details>
<details>
<summary>an impossible index raises an error</summary>

**Expected:** index 0 and 2^56 of a function without inner functions raise an error, with and without the active mode

**How to fix:** Check the index for both modes before you search. If the active mode only searches the heap and finds nothing, an empty table hides the mistake of the script

</details>
<details>
<summary>an inactive proto keeps its debug information</summary>

**Expected:** debug.info gives the same source, line, name and parameters for the inactive proto as for the real inner function

**How to fix:** Make the inactive closure from the Proto itself with luaF\_newLclosure. A new function that you compile in its place has its own source and line

</details>
<details>
<summary>index out of range raises an error</summary>

**Expected:** index 3 of a function with 2 inner functions, and index 0, each raise an error, with and without the active mode

**How to fix:** Subtract 1, compare with sizep as unsigned numbers, and call luaL\_argerror. Count only the direct children, not the functions inside them

</details>
<details>
<summary>accepts a stack level</summary>

**Expected:** level 1 finds an inner function of the function that makes the call

**How to fix:** If the argument is a number, take the closure of L-\>ci - level. Level 0 is your own C function

</details>
<details>
<summary>ProtoProxy has a stable CodeHash</summary>

**Expected:** if the result is a ProtoProxy with a CodeHash, the hash is a whole number, equal for one proto and different for another

**How to fix:** Make the hash from the instructions of the Proto. Do not use an address or the index

</details>
<!-- checks:end -->

## See also

- [`debug.getprotos`](debug.getprotos.md): all inner functions
- [`hookproto`](../Closures/hookproto.md): changes all closures of an inner function
- sUNC: <https://docs.sunc.io/Debug/getproto/>
