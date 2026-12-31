# clonefunction

Makes a separate copy of a function. Scripts keep such a copy so that a later hook, from them or from the game, does not reach it.

**Standard** | [Closures](../README.md#closures) | Also named `clonefunc`

## Syntax

```luau
clonefunction<A..., R...>(Target: (A...) -> R...): (A...) -> R...
```

## Example

```luau
local function Greet()
    return "hello"
end

local Copy = clonefunction(Greet)

hookfunction(Greet, function()
    return "hooked"
end)

print(Greet()) --> hooked
print(Copy()) --> hello
print(Copy == Greet) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to copy. It can be a Luau function, a C function or the result of `newcclosure`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Copy` | `(...any) -> ...any` | A new function with the same behavior. It is not equal to `Target`, and two copies are not equal to each other. |

## Behavior

- The copy has the type of the original. A copy of a C function is a C function.
- The copy has the same environment, also when `setfenv` changed it before. A later `setfenv` on the original does not reach the copy.
- The copy shares the upvalues. If the original counts up a captured variable, the copy sees the new value.
- `debug.info` gives the same source, line, name and parameters for both.
- A copy of a function that can yield can also yield, for example a copy of `pcall`.

Executors differ when you change the constants of the original with `debug.setconstant`. The constants belong to the proto, which both functions share, so on some executors the change reaches the copy. A copy of a hooked function has the behavior of the hook. What it does after a later restore is not defined.

## Errors

| When | What happens |
| --- | --- |
| `Target` is missing or is not a function | An error |

## How to build it

Luau function: allocate a closure with `luaF_newLclosure(L, nupvalues, env, p)` and copy each `uprefs` entry. An entry can hold an `UpVal` pointer. Copy the pointer, not the value behind it, or the two functions stop sharing the variable. The VM function `lua_clonefunction` uses the globals of the calling thread as the environment, so set `env` to the `env` of the original after that call.

C function: allocate with `luaF_newCclosure` and copy `c.f`, `c.cont`, `c.debugname`, `stacksize` and all `c.upvals`. Without `c.cont` a copy of `pcall` cannot yield. Without the upvalues a copy of a `coroutine.wrap` function has no thread. The client encodes `c.f` and `c.cont`, so use its accessors for both reads and writes.

`newcclosure` function: also add the copy to the wrapper map, because the generic handler looks for its own closure there.

Hooked function: the copy does what the original does at this moment. If your C handler finds the hook by the `Closure` pointer, copy the entry of the hook map too.

finalUNC looks at the copy of `string.reverse` with the `debug.info` of a game script. That function comes from Roblox and not from the executor, so a Luau wrapper shows itself there. The copy of a Luau function asks the same `debug.info` which function runs at level 1. A real copy gets itself, and a wrapper gets the original.

> [!WARNING]
> Common mistakes:
>
> - The function returns its input.
> - It returns `function(...) return Target(...) end`, which follows each hook on the original and turns C functions into Luau functions.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"clonefunction"}}
```

**Core checks (7)**

<details>
<summary>copy gives the same results</summary>

**Expected:** the copy of a Luau function, a C function and a newcclosure function returns the same values as the original

**How to fix:** Make a new closure from the same proto (Luau) or the same C function (C), then copy each upvalue. A newcclosure function also needs an entry for the copy in the wrapper map

</details>
<details>
<summary>copy is a different function</summary>

**Expected:** the copy is not equal to the original, and two copies are not equal to each other

**How to fix:** Allocate a new closure object on each call. Do not return the closure that you received, and do not cache the copy

</details>
<details>
<summary>copy has the same type</summary>

**Expected:** a copy of a C function is a C function, and a copy of a Luau function is a Luau function

**How to fix:** Allocate the copy with luaF\_newCclosure for a C function and with luaF\_newLclosure for a Luau function. A Luau function that calls the original is not a copy

</details>
<details>
<summary>copy runs its own code</summary>

**Expected:** while the copy of a Luau function runs, debug.info of a game script gives the copy at level 1 and not the original

**How to fix:** Make a new closure from the same proto with luaF\_newLclosure. If a wrapper calls the original, the original is at level 1 and the wrapper at level 2

</details>
<details>
<summary>copy of a native function is native</summary>

**Expected:** the copy of string.reverse gives the same results, also after an error, and debug.info of a game script shows a C function

**How to fix:** Make a new C closure and copy c.f, c.cont, c.debugname, nupvalues and c.upvals. A Luau function that calls the original is not a copy, because each script can see the difference

</details>
<details>
<summary>a hook on the original does not reach the copy</summary>

**Expected:** the copy keeps the old behavior after hookfunction on the original

**How to fix:** Copy the closure itself. If the copy calls the original, or if both share one entry in your hook map, the hook changes both

</details>
<details>
<summary>copy keeps the environment</summary>

**Expected:** the copy reads globals from the environment of the original, also when setfenv changed it

**How to fix:** Copy cl-\>env to the new closure. The VM function lua\_clonefunction uses the globals of the calling thread instead, so set env after that call

</details>

**Edge cases (12)**

<details>
<summary>a hook on the copy does not reach the original</summary>

**Expected:** the original keeps its behavior after hookfunction on the copy

**How to fix:** Hook the closure and not the proto. The copy and the original share one proto, so a patch in Proto-\>code changes both

</details>
<details>
<summary>a later setfenv does not reach the copy</summary>

**Expected:** the copy keeps its environment when setfenv gives the original a new one

**How to fix:** Store the environment in the new closure. A copy that asks the original for its environment changes with it

</details>
<details>
<summary>copy has the same debug information</summary>

**Expected:** debug.info gives the same source, line, name and parameters for the copy of a Luau function and for the copy of string.reverse

**How to fix:** Use the proto of a Luau function, and copy c.debugname of a C function. A wrapper has its own line, its own name and other parameters

</details>
<details>
<summary>copy shares the upvalues</summary>

**Expected:** a counter is common to the original and the copy: 1, 2, 3

**How to fix:** Copy the entries of l.uprefs with their UpVal pointers. If you make new UpVal objects, each function counts alone

</details>
<details>
<summary>copy of pcall can yield</summary>

**Expected:** a yield inside a copy of pcall stops the coroutine, and the resume gives true and the results

**How to fix:** Copy c.cont together with c.f. pcall has a continuation, and without it a yield raises an error. Roblox keeps both fields encoded, so use the accessors of the client

</details>
<details>
<summary>copy of a newcclosure function can yield</summary>

**Expected:** a yield inside the copy stops the coroutine, and the resume gives the results

**How to fix:** Copy c.cont, and add the copy to the wrapper map that the entry function and the continuation read

</details>
<details>
<summary>copy of a hooked function runs the hook</summary>

**Expected:** a copy that is made while the original has a hook gives the results of the hook

**How to fix:** The copy must do what the original does at this moment. If your C handler finds the hook by the Closure pointer, give the new pointer its own entry in the hook map

</details>
<details>
<summary>copy of a native function gives the same error</summary>

**Expected:** string.rep and its copy give the same error text for a wrong argument

**How to fix:** Copy c.debugname too. The Luau library puts the name of the running function into the text of the error

</details>
<details>
<summary>copies a copy and a method of the engine</summary>

**Expected:** a copy of a copy gives the results of the first function, and a copy of game.IsA works as the method

**How to fix:** Read what the closure is now and not what your list of copies says. A method of the engine is a C closure with a continuation, so copy c.cont too

</details>
<details>
<summary>copies a function of the executor</summary>

**Expected:** a copy of isfolder gives false for a folder that does not exist

**How to fix:** Your own functions can have upvalues, such as a pointer to the workspace. Copy c.upvals and nupvalues of each C closure

</details>
<details>
<summary>rejects values that are not functions</summary>

**Expected:** a number, a string, a table and nil raise an error

**How to fix:** Check the argument with luaL\_checktype(L, 1, LUA\_TFUNCTION)

</details>
<details>
<summary>the copy passes 1000 values</summary>

**Expected:** 1000 arguments reach the copy of each kind of function, and all of them come back

**How to fix:** Copy maxstacksize of the proto, or use the same proto. For a copy of a C function, call lua\_checkstack before you push the arguments

</details>
<!-- checks:end -->

## See also

- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
- [`comparefunctions`](comparefunctions.md): tells whether two functions have the same code and the same captured values
- [`newcclosure`](newcclosure.md): wraps a Luau function in a C closure that behaves the same
