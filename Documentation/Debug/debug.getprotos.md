# debug.getprotos

Returns all functions that are defined directly inside a function. You can inspect them, also when they never ran, but you cannot run them.

**Standard** | [Debug](../README.md#debug) | Also named `getprotos`

## Syntax

```luau
debug.getprotos(Target: (...any) -> ...any | number): {any}
```

## Example

```luau
local function Outer()
    local function First()
        return "one"
    end

    local function Second()
        return "two"
    end

    return First, Second
end

local Protos = debug.getprotos(Outer)

print(#Protos, debug.info(Protos[2], "n")) --> 2 Second
print(#debug.getprotos(Outer())) --> 0
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | function or number | A Luau function, or a level of the call stack. Level 1 is the function that makes the call. Some executors also accept a `ProtoProxy`, the value that `debug.getproto` gives there. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Protos` | {any} | A list without holes, in the order of the source. Each entry is an inactive function, or a `ProtoProxy` in some executors. |

## Behavior

- Functions that never ran, and functions that the script never uses, are in the list.
- Only direct children are in it. A function without inner functions gives an empty table.
- At optimization level 2, Luau can copy a small local function into its caller. The functions inside it then also appear in the list of the caller.
- Each entry keeps the name, the source and the line of its function, so `debug.info` works on it.
- A call of an entry raises an error or returns nothing, as sUNC says. Athena and Velocity return functions that you can call, and one check notices that.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a C function | The function raises an error. |
| `Target` is not a function and not a level | An error is usual. No document gives a rule. |

## How to build it

1. If your version of Luau has lazy protos, build the proto first. If not, `sizep` is 0.
2. Copy `p[0]` to `p[sizep - 1]` of the `Proto`.
3. Turn each one into the same inactive value that `debug.getproto` gives.

**Common mistakes**

- A search in the heap. A function that never ran has no closures.
- Adding the inner functions of the inner functions.
- `nil` in place of an empty table.
- An empty function without the name of the original. Scripts search the list by name.

## What finalUNC checks

In the finalUNC lobby, the server puts ten game functions with ten words in a random order, and only the server knows the order. So a function that knows only your own scripts cannot pass there. The words are in the inner functions, and the check reads them with `debug.info` and `getconstants`. In other games, the check reads the inner function of `FlagUtil.getUserFlag`, a default script of Roblox.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"debug.getprotos"}}
```

**Core checks (5)**

<details>
<summary>returns the direct inner functions</summary>

**Expected:** a function with two inner functions gives a list of 2, although one of them contains a third function

**How to fix:** Copy p\[0\] to p\[sizep - 1\] of the Proto. Do not add the protos of the inner functions

</details>
<details>
<summary>reads the inner functions of the game</summary>

**Expected:** in the finalUNC lobby, ten game functions give one proto each, and their names or their constants have the ten words that the server put there. In other games, the inner function of a default function of Roblox has its text

**How to fix:** Read p and sizep of a Proto that Roblox loaded. If the function has a lazy proto, build it first. Let debug.info and getconstants accept the value that you return

</details>
<details>
<summary>function without inner functions gives an empty list</summary>

**Expected:** the list has no entries

**How to fix:** Return a new empty table when sizep is 0. Do not return nil and do not add the function itself

</details>
<details>
<summary>C function raises an error</summary>

**Expected:** debug.getprotos(math.abs) raises an error

**How to fix:** Check isC first and raise an error. A C closure has no Proto, so l.p is a wrong pointer

</details>
<details>
<summary>entries have the constants of the inner functions</summary>

**Expected:** getconstants of entry 1 has the text of the first inner function, and getconstants of entry 2 does not

**How to fix:** Keep the order of Proto.p, which is the order in the source. Let getconstants accept the entries of the list

</details>

**Edge cases (5)**

<details>
<summary>entries keep the names of the inner functions</summary>

**Expected:** debug.info gives the same name for each entry as for the living closure of that inner function

**How to fix:** Copy debugname, source and linedefined of the inner Proto to the inactive one. If you return a ProtoProxy, let debug.info accept it

</details>
<details>
<summary>finds functions that never ran</summary>

**Expected:** a function that was compiled and not called already gives its 50 inner functions in order

**How to fix:** Read sizep of the Proto, and build a lazy proto first. Do not search the heap for closures, because none exist yet

</details>
<details>
<summary>reads the protos of an inner function</summary>

**Expected:** the closure of the second inner function has exactly one proto, the third function

**How to fix:** Use the Proto of the closure that you receive, not the Proto of the main function of the script

</details>
<details>
<summary>inactive protos do not run</summary>

**Expected:** an entry is not the living closure, and a call raises an error or does not give the result of the inner function

**How to fix:** Return closures with an empty body or proxies. A working closure has no valid upvalues, so an assignment to one follows a wrong pointer

</details>
<details>
<summary>accepts a stack level</summary>

**Expected:** level 1 gives the inner functions of the function that makes the call

**How to fix:** If the argument is a number, take the closure of L-\>ci - level. Level 0 is your own C function

</details>
<!-- checks:end -->

## See also

- [`debug.getproto`](debug.getproto.md): one inner function, and its living closures
- [`debug.getconstants`](debug.getconstants.md): accepts the entries
- sUNC: <https://docs.sunc.io/Debug/getprotos/>
