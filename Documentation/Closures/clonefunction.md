# clonefunction

Makes a separate copy of a function. Scripts keep such a copy so that a later hook, from them or from the game, does not reach it.

**Standard** | Closures | Also named `clonefunc`

## Syntax

```luau
clonefunction<A..., R...>(Target: (A...) -> R...): (A...) -> R...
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

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| copy gives the same results | Core | the copy of a Luau function, a C function and a newcclosure function returns the same values as the original | Make a new closure from the same proto (Luau) or the same C function (C), then copy each upvalue. A newcclosure function also needs an entry for the copy in the wrapper map |
| copy is a different function | Core | the copy is not equal to the original, and two copies are not equal to each other | Allocate a new closure object on each call. Do not return the closure that you received, and do not cache the copy |
| copy has the same type | Core | a copy of a C function is a C function, and a copy of a Luau function is a Luau function | Allocate the copy with luaF_newCclosure for a C function and with luaF_newLclosure for a Luau function. A Luau function that calls the original is not a copy |
| copy runs its own code | Core | while the copy of a Luau function runs, debug.info of a game script gives the copy at level 1 and not the original | Make a new closure from the same proto with luaF_newLclosure. If a wrapper calls the original, the original is at level 1 and the wrapper at level 2 |
| copy of a native function is native | Core | the copy of string.reverse gives the same results, also after an error, and debug.info of a game script shows a C function | Make a new C closure and copy c.f, c.cont, c.debugname, nupvalues and c.upvals. A Luau function that calls the original is not a copy, because each script can see the difference |
| a hook on the original does not reach the copy | Core | the copy keeps the old behavior after hookfunction on the original | Copy the closure itself. If the copy calls the original, or if both share one entry in your hook map, the hook changes both |
| copy keeps the environment | Core | the copy reads globals from the environment of the original, also when setfenv changed it | Copy cl->env to the new closure. The VM function lua_clonefunction uses the globals of the calling thread instead, so set env after that call |
| a hook on the copy does not reach the original | Strict | the original keeps its behavior after hookfunction on the copy | Hook the closure and not the proto. The copy and the original share one proto, so a patch in Proto->code changes both |
| a later setfenv does not reach the copy | Strict | the copy keeps its environment when setfenv gives the original a new one | Store the environment in the new closure. A copy that asks the original for its environment changes with it |
| copy has the same debug information | Strict | debug.info gives the same source, line, name and parameters for the copy of a Luau function and for the copy of string.reverse | Use the proto of a Luau function, and copy c.debugname of a C function. A wrapper has its own line, its own name and other parameters |
| copy shares the upvalues | Strict | a counter is common to the original and the copy: 1, 2, 3 | Copy the entries of l.uprefs with their UpVal pointers. If you make new UpVal objects, each function counts alone |
| copy of pcall can yield | Strict | a yield inside a copy of pcall stops the coroutine, and the resume gives true and the results | Copy c.cont together with c.f. pcall has a continuation, and without it a yield raises an error. Roblox keeps both fields encoded, so use the accessors of the client |
| copy of a newcclosure function can yield | Strict | a yield inside the copy stops the coroutine, and the resume gives the results | Copy c.cont, and add the copy to the wrapper map that the entry function and the continuation read |
| copy of a hooked function runs the hook | Strict | a copy that is made while the original has a hook gives the results of the hook | The copy must do what the original does at this moment. If your C handler finds the hook by the Closure pointer, give the new pointer its own entry in the hook map |
| copies a function of the executor | Strict | a copy of isfolder gives false for a folder that does not exist | Your own functions can have upvalues, such as a pointer to the workspace. Copy c.upvals and nupvalues of each C closure |
| rejects values that are not functions | Strict | a number, a string, a table and nil raise an error | Check the argument with luaL_checktype(L, 1, LUA_TFUNCTION) |
<!-- checks:end -->

## See also

- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
- [`comparefunctions`](comparefunctions.md): tells whether two functions have the same code and the same captured values
- [`newcclosure`](newcclosure.md): wraps a Luau function in a C closure that behaves the same
