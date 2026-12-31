# newcclosure

Wraps a Luau function in a C closure that behaves the same. Hooks need it when the target is native, because a game can test the type of the function.

**Standard** | [Closures](../README.md#closures)

## Syntax

```luau
newcclosure<A..., R...>(Target: (A...) -> R..., Name: string?): (A...) -> R...
```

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

## How to build it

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
Run only these checks:

```lua
shared.finalUNC = {Only = {"newcclosure"}}
```

**Core checks (7)**

<details>
<summary>returns a C function</summary>

**Expected:** debug.info of a game script gives the source \[C\] for the wrapper, and a yield in the same wrapper stops the coroutine of the caller

**How to fix:** Create a native closure with lua\_pushcclosurek. A Luau wrapper, or a list that only makes iscclosure lie, does not change isC. A function from coroutine.wrap is native, but it cannot pass on a yield

</details>
<details>
<summary>passes all values</summary>

**Expected:** each argument and each result goes through, with nil in the middle and at the end, and also with no values

**How to fix:** Call the function with lua\_gettop(L) - 1 arguments and LUA\_MULTRET, then return the new stack size. A count that stops at nil loses values

</details>
<details>
<summary>works for each call</summary>

**Expected:** the wrapped function runs on each of three calls: 1, 2, 3

**How to fix:** Do not return coroutine.wrap(Target). It works once, and the second call raises the error for a dead coroutine

</details>
<details>
<summary>each wrapper runs its own function</summary>

**Expected:** three wrappers give the results of their own functions, in any order

**How to fix:** Find the wrapped function through the Closure of the running frame. One global slot for the wrapped function makes each wrapper run the newest function

</details>
<details>
<summary>coroutine.yield works inside</summary>

**Expected:** a yield in the wrapped function stops the coroutine of the caller, and the resume values reach the function

**How to fix:** Give the C closure a continuation that returns its results, and return -1 when lua\_call comes back with a yield, as luaL\_callyieldable does. Without a continuation the yield raises an error. With a new coroutine for each call the yield ends the call too early

</details>
<details>
<summary>task.wait works inside</summary>

**Expected:** a wrapped function that waits returns its results after the wait

**How to fix:** Let the scheduler resume the thread that called the wrapper. The continuation of the C closure then returns the results

</details>
<details>
<summary>the wrapped function stays alive</summary>

**Expected:** after a garbage collection, 200 wrappers still return the values of their own functions

**How to fix:** Hold the wrapped function in a registry reference, and free it only when the collector frees the wrapper. A weak table or a raw pointer lets the function die

</details>

**Edge cases (17)**

<details>
<summary>runs on the thread of the caller</summary>

**Expected:** coroutine.running() is the same inside and outside of the wrapper, and the wrapper is on the call stack of the function

**How to fix:** Call the function on the same lua\_State. A wrapper with its own coroutine changes the thread, its identity and its call stack

</details>
<details>
<summary>an error has no Luau position</summary>

**Expected:** error("boom") in the wrapped function gives a message with "boom" and without a line number, when pcall calls the wrapper

**How to fix:** A C function has no current line, so its errors have no position. Catch the error in the handler, remove the "source:line: " part that the wrapped function added, and raise it again

</details>
<details>
<summary>error values stay the same</summary>

**Expected:** a table arrives as the same table, before and after a yield, and a string of 5000 bytes with a zero byte arrives in full

**How to fix:** Raise the original value again with lua\_error. luaL\_error with "%s" turns tables into strings and stops at the first zero byte. In the continuation, check the status argument, because an error after a yield arrives there

</details>
<details>
<summary>can call itself</summary>

**Expected:** a factorial that goes through the wrapper 20 times gives 20!

**How to fix:** Find the wrapped function through the closure of the running frame, L-\>ci-\>func. A global slot for the current function is wrong after the first inner call

</details>
<details>
<summary>two threads can wait inside</summary>

**Expected:** each thread gets its own values back, also when the second thread ends first

**How to fix:** Keep all data of a call on the stack of its lua\_State. Do not store the current call in a global or in the wrapper entry

</details>
<details>
<summary>works as a callback of table.sort</summary>

**Expected:** table.sort accepts a wrapped comparator, and a comparator that yields gives a normal error

**How to fix:** Use lua\_call and let lua\_yield refuse the yield. If the wrapper hides the C-call boundary, the VM leaves table.sort in the middle and its state is damaged

</details>
<details>
<summary>stops when the thread is cancelled</summary>

**Expected:** after task.cancel, a wrapped function that waits never goes on

**How to fix:** Let the wrapped function run on the thread of the caller. If it waits on a thread of its own, task.cancel closes only the outer thread, and the function goes on later

</details>
<details>
<summary>works as a metamethod and as a listener</summary>

**Expected:** a wrapped function answers as \_\_index of a table, and it gets the value of a BindableEvent

**How to fix:** Do not read the caller to find the wrapped function. The VM and the engine call the wrapper too, and then there is no Luau function below it

</details>
<details>
<summary>works deep inside other coroutines</summary>

**Expected:** a wrapper gives its results inside 100 coroutines that wait for each other

**How to fix:** Use lua\_call on the thread of the caller. A new coroutine or a nested lua\_pcall for each wrapper uses up the limit of nested C calls (LUAI\_MAXCCALLS, 200)

</details>
<details>
<summary>shows no upvalues</summary>

**Expected:** debug.getupvalues gives an empty table for the wrapper, or raises an error because it is a C function

**How to fix:** Do not keep the wrapped function in c.upvals, because scripts can read it there. Use a side map with the Closure pointer as the key

</details>
<details>
<summary>uses the given name</summary>

**Expected:** debug.info shows the second argument as the name of the wrapper, also after a garbage collection. An executor without this argument skips the check

**How to fix:** Pass the name as the debugname of lua\_pushcclosurek. Since release 0.732 the VM makes a Luau string from it. An older VM keeps only your pointer, so give it a copy that lives as long as the wrapper

</details>
<details>
<summary>wraps a native function</summary>

**Expected:** a wrapper of string.rep gives its result, and a wrapper of error raises the given value

**How to fix:** Accept each function type. The wrapper only calls what it gets, so it makes no difference if that is Luau or C

</details>
<details>
<summary>pcall works in the function</summary>

**Expected:** a wrapped function catches an error with pcall, also after task.wait, and returns it

**How to fix:** Run the function with lua\_call on the thread of the caller. Do not add an error guard of your own between the wrapper and the function

</details>
<details>
<summary>wraps a wrapper</summary>

**Expected:** a wrapper around a wrapper passes its values and can yield

**How to fix:** The function that you wrap can be a C closure of your own. Give each wrapper its own entry, and return -1 when the inner call yields

</details>
<details>
<summary>rejects values that are not functions</summary>

**Expected:** a number, a string, a table and nil raise an error

**How to fix:** Check the argument with luaL\_checktype(L, 1, LUA\_TFUNCTION) when newcclosure runs, not at the first call of the wrapper

</details>
<details>
<summary>passes 1000 values</summary>

**Expected:** 1000 arguments reach the function, and all of them come back

**How to fix:** Call lua\_checkstack before you push the arguments and the results. A C function has only 20 free stack slots, and more values write past the end of the stack

</details>
<details>
<summary>can be the main function of a coroutine</summary>

**Expected:** coroutine.wrap and coroutine.create start the wrapper, a yield in it gives its values, and the next resume goes on after the yield

**How to fix:** When the wrapper is the first function of a thread, there is no Luau caller below it. Read the arguments from L itself, and finish the call in the continuation

</details>
<!-- checks:end -->

## See also

- [`iscclosure`](iscclosure.md): tells whether a function is native code
- [`isnewcclosure`](isnewcclosure.md): tells whether newcclosure made the function
- [`newlclosure`](newlclosure.md): wraps any function in a new Luau closure that calls it
- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
