# newcclosure

Wraps a Luau function in a C closure that behaves the same. Hooks need it when the target is native, because a game can test the type of the function.

**Standard** | Closures

## Syntax

```luau
newcclosure<A..., R...>(Target: (A...) -> R..., Name: string?): (A...) -> R...
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The Luau function to wrap |
| `Name` | `string?` | The name that `debug.info(Wrapper, "n")` shows. sUNC does not define it, but most executors have it, such as Volt, Wave, Potassium and Lynx. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Wrapper` | `(...any) -> ...any` | A C function that calls `Target` |

## Behavior

- `iscclosure` gives `true` for the wrapper, and `debug.info(Wrapper, "s")` gives `[C]`.
- All arguments and results go through with their count, with `nil` in the middle and at the end.
- You can call the wrapper many times, from many threads at once, and from inside itself.
- `Target` runs on the thread of the caller. `coroutine.running()` is the same inside and outside.
- `Target` can yield. `coroutine.yield` stops the coroutine of the caller, and `task.wait` works. The old UNC page says that a yield raises an error. The newer sUNC page asks for yields, and finalUNC follows it.
- Errors look like errors of a C function. When `pcall` calls the wrapper, the message has no source and no line number. Error values that are not strings do not change.
- The wrapper shows no upvalues. `debug.getupvalues` gives an empty table or raises an error.

Executors differ on the default name: Volt and Wave use the name of `Target`. They also differ on the position in a message when a Luau function calls the wrapper. sUNC does not define `newcclosure` with a C function: Real and Athena return the same function. If you wrap one Luau function twice, Athena can return the first wrapper again.

## Errors

| When | What happens |
| --- | --- |
| `Target` is missing or is not a function | An error |

## Example

```luau
local Double = newcclosure(function(Number)
    task.wait()

    return Number * 2
end)

print(Double(21)) --> 42
print(iscclosure(Double)) --> true
print(debug.info(Double, "s")) --> [C]

local Fail = newcclosure(function()
    error("no luck")
end)

print(pcall(Fail)) --> false no luck
```

## Notes for executor developers

Create the wrapper with `lua_pushcclosurek`, one generic entry function and one generic continuation. Do not use `coroutine.wrap`: it works once, ends at the first yield and runs on another thread.

1. Keep a map from the wrapper `Closure` pointer to a registry reference of `Target`. Do not put `Target` in `c.upvals`, because scripts can read it there.
2. In the entry function, find `Target` through `clvalue(L->ci->func)`. Push it below the arguments and call it with `LUA_MULTRET`. If `Target` yields, `lua_call` comes back with the thread status `LUA_YIELD`: return -1 then. Otherwise return `lua_gettop(L)`. `luaL_callyieldable` does all of this.
3. The continuation returns `lua_gettop(L)` results. If you use a protected call to change error texts, the continuation gets the status of an error after a yield. Check it and raise the error again.
4. For the error style, remove the position that the frame of `Target` added, and raise the value with `lua_error`. Work with the string length and not with a C string, because a message can have zero bytes.
5. Pass `Name` as the debug name. Since Luau 0.732, `lua_pushcclosurek` makes a Luau string from it. An older version keeps only the pointer, so give it a copy that lives as long as the wrapper.
6. When the collector frees the wrapper, remove the map entry and the reference. If the entry stays, a new closure at the same address looks like a wrapper.

finalUNC asks the `debug.info` of a game script about the wrapper, and then the same wrapper must pass on a yield. A Luau function fails the first part, and a function from `coroutine.wrap` fails the second.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns a C function | Core | debug.info of a game script gives the source [C] for the wrapper, and a yield in the same wrapper stops the coroutine of the caller | Create a native closure with lua_pushcclosurek. A Luau wrapper, or a list that only makes iscclosure lie, does not change isC. A function from coroutine.wrap is native, but it cannot pass on a yield |
| passes all values | Core | each argument and each result goes through, with nil in the middle and at the end, and also with no values | Call the function with lua_gettop(L) - 1 arguments and LUA_MULTRET, then return the new stack size. A count that stops at nil loses values |
| works for each call | Core | the wrapped function runs on each of three calls: 1, 2, 3 | Do not return coroutine.wrap(Target). It works once, and the second call raises the error for a dead coroutine |
| each wrapper runs its own function | Core | three wrappers give the results of their own functions, in any order | Find the wrapped function through the Closure of the running frame. One global slot for the wrapped function makes each wrapper run the newest function |
| coroutine.yield works inside | Core | a yield in the wrapped function stops the coroutine of the caller, and the resume values reach the function | Give the C closure a continuation that returns its results, and return -1 when lua_call comes back with a yield, as luaL_callyieldable does. Without a continuation the yield raises an error. With a new coroutine for each call the yield ends the call too early |
| task.wait works inside | Core | a wrapped function that waits returns its results after the wait | Let the scheduler resume the thread that called the wrapper. The continuation of the C closure then returns the results |
| runs on the thread of the caller | Strict | coroutine.running() is the same inside and outside of the wrapper, and the wrapper is on the call stack of the function | Call the function on the same lua_State. A wrapper with its own coroutine changes the thread, its identity and its call stack |
| an error has no Luau position | Strict | error("boom") in the wrapped function gives a message with "boom" and without a line number, when pcall calls the wrapper | A C function has no current line, so its errors have no position. Catch the error in the handler, remove the "source:line: " part that the wrapped function added, and raise it again |
| error values stay the same | Strict | a table arrives as the same table, before and after a yield, and a string of 5000 bytes with a zero byte arrives in full | Raise the original value again with lua_error. luaL_error with "%s" turns tables into strings and stops at the first zero byte. In the continuation, check the status argument, because an error after a yield arrives there |
| can call itself | Strict | a factorial that goes through the wrapper 20 times gives 20! | Find the wrapped function through the closure of the running frame, L->ci->func. A global slot for the current function is wrong after the first inner call |
| two threads can wait inside | Strict | each thread gets its own values back, also when the second thread ends first | Keep all data of a call on the stack of its lua_State. Do not store the current call in a global or in the wrapper entry |
| the wrapped function stays alive | Core | after a garbage collection, 200 wrappers still return the values of their own functions | Hold the wrapped function in a registry reference, and free it only when the collector frees the wrapper. A weak table or a raw pointer lets the function die |
| works as a callback of table.sort | Strict | table.sort accepts a wrapped comparator, and a comparator that yields gives a normal error | Use lua_call and let lua_yield refuse the yield. If the wrapper hides the C-call boundary, the VM leaves table.sort in the middle and its state is damaged |
| shows no upvalues | Strict | debug.getupvalues gives an empty table for the wrapper, or raises an error because it is a C function | Do not keep the wrapped function in c.upvals, because scripts can read it there. Use a side map with the Closure pointer as the key |
| uses the given name | Strict | debug.info shows the second argument as the name of the wrapper, also after a garbage collection. An executor without this argument skips the check | Pass the name as the debugname of lua_pushcclosurek. Since release 0.732 the VM makes a Luau string from it. An older VM keeps only your pointer, so give it a copy that lives as long as the wrapper |
| rejects values that are not functions | Strict | a number, a string, a table and nil raise an error | Check the argument with luaL_checktype(L, 1, LUA_TFUNCTION) when newcclosure runs, not at the first call of the wrapper |
<!-- checks:end -->

## See also

- [`iscclosure`](iscclosure.md): tells whether a function is native code
- [`isnewcclosure`](isnewcclosure.md): tells whether newcclosure made the function
- [`newlclosure`](newlclosure.md): wraps any function in a new Luau closure that calls it
- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
