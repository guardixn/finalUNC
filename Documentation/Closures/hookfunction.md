# hookfunction

Replaces the behavior of a function for every caller and gives you a function that still runs the old behavior. Scripts use it to watch, change or block calls that the game makes.

**Standard** | Closures | Also named `replaceclosure`, `hookfunc`, `detour_function`, `detourfunction`

## Syntax

```luau
hookfunction<A1..., R1..., A2..., R2...>(Target: (A1...) -> R1..., Hook: (A2...) -> R2..., Filter: Filter?): (A1...) -> R1...
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function that you want to change. It can be a Luau function, a native C function or the result of `newcclosure`. |
| `Hook` | `(...any) -> ...any` | The function that runs in place of `Target`. It can be any of the same three types. |
| `Filter` | `Filter?` | A [call filter](getfilter.md). Only calls that it matches run the hook. Athena, Lynx and Madium have this parameter. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Original` | `(...any) -> ...any` | A new function with the behavior that `Target` had before this call. It does not enter `Hook`. |

## Behavior

- The change is in place. Each variable, table field and upvalue that holds `Target` runs the hook, in each thread of the same Luau VM.
- `Hook` gets the arguments of the call, and the caller gets the results of `Hook`. The number of values stays the same, with `nil` in the middle and at the end.
- With a filter, `Hook` gets only the calls that match. All other calls go to the old behavior. Lynx refuses a filter for a Luau target.
- `Hook` runs on the thread that called `Target`. It can yield if the caller can yield.
- A hook on a hooked function goes on top. The second original runs the first hook, and the first original runs the real function.
- `hookfunction(Target, Original)` puts the old behavior back. `restorefunction` does the same and also removes the hook record.
- A call of `Target` that already runs, or that waits in a yield, finishes with the old code. Only new calls run the hook.
- `Target` and `Hook` keep their own environments and their own upvalues.
- A C function stays a C function while it is hooked. What `debug.info` shows for a hooked Luau function depends on the executor.

Executors differ on the upvalue limit. The sUNC and UNC docs say that a Luau hook must not have more upvalues than a Luau target. Some executors accept it, and some raise an error. Both are fine for finalUNC. To be safe, wrap the hook with `newcclosure` or `newlclosure`, because a wrapper has no upvalues.

Some calls never reach a hook. The Luau compiler turns direct calls of builtins such as `math.abs(x)` into fast calls that do not look at the function. Since Luau 0.735 this also applies to `pcall` and `xpcall`, and since 0.745 to `table.create` and `table.clear`. The hook runs when the script calls the builtin through a variable, or when its environment is not safe. `game:IsLoaded()` is a namecall and does not use the function in `game.IsLoaded`. Use `hookmetamethod` with `__namecall` for that.

## Errors

| When | What happens |
| --- | --- |
| An argument is missing or is not a function | An error. `Target` does not change. |
| `Hook` has more upvalues than a Luau `Target` | An error on executors with this limit. Wrap the hook in `newcclosure`. |
| `Hook` raises an error | The caller of `Target` gets the same error value |

## Example

```luau
local Prefix = "Hello, "
local Calls = 0

local function Greet(Name)
    Calls += 1

    return Prefix .. Name
end

local Original
Original = hookfunction(Greet, function(Name)
    return Original(string.upper(Name)) .. "!"
end)

print(Greet("sam")) --> Hello, SAM!
print(Original("sam")) --> Hello, sam

hookfunction(Greet, Original)
print(Greet("sam")) --> Hello, sam
```

## Notes for executor developers

A function value is a pointer to a `Closure`. Change that object, not the global that holds it.

For a Luau target:

1. Make the original first: a new closure with the old proto, the same `env` and copies of the `uprefs` entries. Copy the `UpVal` pointers, not the values, so counters stay shared.
2. Give the target a small stub proto that has the hook in its constant table and calls it with all arguments. Give the stub the same `nups` as the old proto. The collector asserts that `nupvalues` and `nups` are equal.
3. Do not touch `uprefs`, `nupvalues` or `env` of the target. The closure was allocated for its first upvalue count. A frame that already runs reads its upvalues from the closure, so an overwrite breaks it.
4. Keep the old proto alive while a `CallInfo` uses it. The collector marks the values on a stack, but it does not mark `ci->p`.

For a C target or a `newcclosure` target:

1. Make the original with the old `c.f`, `c.cont`, `c.debugname`, `stacksize` and all `c.upvals`. For a `newcclosure` target, give the original its own entry in the wrapper map.
2. Set `c.f` to one generic handler. It finds the hook through `clvalue(L->ci->func)` in a side map and calls it with `lua_call` and `LUA_MULTRET`. If the thread status is `LUA_YIELD` after the call, it returns -1.
3. Set `c.cont` to a continuation that returns `lua_gettop(L)` results. Without it, a yield in the hook raises "attempt to yield across metamethod/C-call boundary".
4. When a thread resumes a C frame, the VM reads `c.cont` at that moment. The continuation must also finish frames that started before the hook.

> [!WARNING]
> Common mistakes:
>
> - The hook map uses the proto or `c.f` as its key, so similar functions change too.
> - The second hook overwrites the saved original.
> - The hook runs in a new coroutine.
> - The error value becomes a C string.
> - The handler pushes many arguments without `lua_checkstack`.
> - The map holds a raw pointer to the hook, so the collector frees it.

> [!NOTE]
> Three checks can crash a client with a wrong implementation: a garbage collection during a waiting call, endless recursion, and a second run of the source line of a hooked function. They run only with `Crash = true`.

One check hooks `game.IsLoaded`, which other scripts can use too. It keeps a hook that another script made before.

A script cannot imitate this function. finalUNC hooks `string.reverse` and then calls `Text:reverse()`: the VM takes the function from the metatable of strings, so only a change of the `Closure` reaches the call. In the finalUNC lobby, a script of the game also calls its own hooked function, and the server says if that script got the text of the hook.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| the VM runs the hook | Core | with a hook on string.reverse, Text:reverse() and an old reference to the function both give the result of the hook. The original still reverses text, and hookfunction with the original undoes the hook | For Text:reverse(), the VM reads the function from the metatable of strings, which no script can change. Only a change in the Closure object reaches this call. A new function in the global environment or in a table does not |
| every old reference runs the hook | Core | a table field and an upvalue that got the function before the hook both run the hook, also in code that called the function 200 times before | Change the Closure object in place. If you only write a new function to a global or to a table field, all copies of the reference keep the old code |
| the hook can call the original | Core | the returned function is not the target, runs the old code, and does not enter the hook again | Before you change the target, make a new closure with the old proto (Luau) or the old C function (C) and return it. If you return the target itself, a hook that calls the original never ends |
| hooks a Luau function | Core | a Luau target works with a Luau hook and with a C hook, and the original still works | Point the target at a stub proto that calls the hook. A copy of l.p alone lets the hook read the upvalues of the target, and a C function pointer in l.p makes the VM read native code as a Proto |
| hooks a C function | Core | a C target that has an upvalue works with a Luau hook and with a C hook, and the original still works | Set c.f to a generic handler that finds the hook by the Closure pointer. The original needs c.f, c.cont and each entry of c.upvals. Without the upvalues, functions such as the result of coroutine.wrap read a wrong value and can crash |
| accepts a newcclosure hook | Core | a Luau target and a C target both work with a hook that newcclosure made | The generic newcclosure handler finds its Luau function by the Closure pointer. If you copy c.f to the target, add an entry for the target to that map too, or call the hook closure itself |
| hooks a newcclosure function | Core | a newcclosure target works with a Luau hook, a C hook and a newcclosure hook, and the original runs the wrapped function | Give the original its own entry in the wrapper map before you change the entry of the target. If both share one entry, the original runs the hook. If the old entry stays, the target ignores a C hook |
| keeps the number of values | Core | the hook gets each argument and the caller gets each result, with nil in the middle and at the end, and also with no values. A target without parameters still gives all arguments to the hook | Use the real stack size (lua_gettop) for the arguments and LUA_MULTRET for the results. A fixed count, or a count that stops at nil, loses values. The stub of a Luau target must be vararg, whatever the target was |
| a second hook goes on top of the first | Core | the target runs the second hook, the second original runs the first hook, and the first original runs the real function | On each hook, save the behavior that the target has at that moment. If you always save the first state, the second original skips the first hook |
| a hook with the original puts the old behavior back | Core | after hookfunction(Target, Original), the target gives its old results | Accept the returned original as a hook. Look up what it runs when you store it. If the original only points at the target, the two call each other without an end |
| newcclosure removes the upvalue limit | Core | a Luau target with two upvalues accepts a newcclosure hook whose function has five upvalues | Count the upvalues of the wrapper, which are zero. Keep the wrapped function in a registry reference or a side map, so its upvalues never touch the target |
| a C function takes a hook with five upvalues | Strict | a C target accepts a Luau hook with more upvalues than the target has | Do not apply the upvalue limit to C targets. Keep the hook closure in a side map and call it from the C handler, so nothing is copied into c.upvals |
| too many upvalues never break the target | Strict | a Luau hook with more upvalues than its Luau target works fully, or hookfunction raises an error and the target stays as it was | A closure is allocated for the upvalue count that it had at its creation. Never write more entries into uprefs and never change nupvalues. Use a stub proto that calls the hook, or check the count before you change anything |
| passes 1000 values | Strict | 1000 arguments reach the hook and the original, and all of them come back | Call lua_checkstack before you push the arguments. A C function has only 20 free stack slots, and more values write past the end of the stack |
| each level of a recursion enters the hook | Strict | a function that calls itself runs the hook at each level, also when the original starts the recursion | A recursive function reaches itself through an upvalue, which still holds the target. Hook the closure for all calls, and do not switch the hook off while it runs |
| a waiting call of a Luau function finishes with the old code | Strict | a call that waits in the target during the hook ends with the old constants, upvalues and inner functions, and the next call runs the hook | A running frame keeps its old proto, but it reads upvalues from the closure. Do not overwrite l.uprefs, nupvalues or env of the target. Change only the entry point, and keep the old proto alive while a frame uses it |
| a function can hook itself | Strict | the running call returns its old values, and the next call runs the hook | Do not replace the code or the upvalues of a frame that runs now. Leave l.uprefs alone and let only new calls enter the hook |
| a waiting call of a newcclosure function finishes | Strict | a call that waits in the wrapper during the hook ends with its own results, and the next call runs the hook | When a thread resumes a C frame, the VM reads c.cont from the closure at that moment. Use one continuation that finishes the frame that it gets, and do not free the old wrapper entry while a thread is inside |
| the hook can yield | Strict | coroutine.yield and task.wait work in a hook, the hook gets the values of the resume, and its results reach the caller | Give the C handler a continuation (c.cont) that returns the results of the finished call, and return -1 from the handler when lua_call comes back with a yield. Without the continuation, a yield raises the error for a yield across a C-call boundary |
| the original can yield after the hook yields | Strict | one call can wait in the hook and then in the original, and each resume reaches the right place | The original needs the continuation of the old function. For a newcclosure target, copy c.cont and the wrapper entry together |
| a hook from another thread works everywhere | Strict | a thread that waited before the hook runs the hook on its own thread, although the thread that made the hook has ended | Store hooks for each Closure and not for each lua_State, and call the hook on the lua_State that called the target. A new thread for the hook gives a wrong coroutine.running() and breaks yields |
| two threads can wait in the hook | Strict | each thread keeps its own values, also when the second thread ends first | Keep all state of a call on the stack of its lua_State. A single slot for the current target or the current hook mixes the two calls |
| a copied hook goes on and off | Strict | three rounds of hookfunction with a clone of one newcclosure hook, and then with the original, run the hook three times | Remote spies turn their hook on and off like this. Let the clone share the wrapped function of the newcclosure, and do not keep a layer when a script puts the original back |
| a game script runs the hook | Core | a call on the thread of a game script gives the results of the hook | Hook the closure itself, so the hook works for every thread of the Luau state and not only for the threads of the executor |
| changes a function of the game | Core | a script of the lobby calls its own hooked function and tells the server which text it got: the text of the hook, and the old text after hookfunction with the original | A function of the game is not different from a function of your script. Look it up by its Closure pointer, and do not depend on code that you add when a script is compiled |
| a call filter limits the hook | Strict | with a filter as the third argument, only calls that match run the hook. An executor without filters skips the check | Install the function that getfilter would make from the filter, the original and the hook. If you ignore the third argument, the hook gets every call |
| a similar function keeps its behavior | Strict | a hook on one of two functions from the same source line or from the same C function does not change the other one | Use the Closure pointer as the key. A patch in Proto->code reaches each closure of that proto, and a detour of the native code at c.f reaches each closure of that C function |
| one hook can serve two targets | Strict | both targets run the hook, each original runs its own function, and the hook function itself does not change | Do not swap the contents of the target and the hook. Read the hook, leave it as it is, and make a new closure for each original |
| the original shares the live upvalues | Strict | a counter goes on from its last value when the original changes it, and other functions see the change | Copy the entries of l.uprefs with their UpVal pointers. A copy of the values gives the original its own counter |
| keeps both environments | Core | the hook reads globals from its own environment, the original reads them from the environment of the target, and getfenv(Target) stays the same | Each Closure has its own env field, and GETGLOBAL and GETIMPORT use it. Do not copy env between the target and the hook |
| errors from the hook arrive unchanged | Strict | pcall gets the same table, and a string of 1200 bytes with zero bytes arrives in full | Let the error go through, or pass the original value to lua_error. A trip through a C string or luaL_error turns tables into strings and cuts each string at its first zero byte |
| a hooked C function stays a C function | Strict | debug.info gives the source [C] and iscclosure gives true while a Luau hook is on a C function | Keep isC set and send the call through a C handler. If you turn the closure into a Luau closure, scripts see the change and running frames read the wrong union fields |
| rejects bad arguments | Strict | a call without two functions raises an error, and the target keeps its behavior | Check both arguments with luaL_checktype(L, Index, LUA_TFUNCTION) before the first change |
| the hook stays alive | Core | after a garbage collection, 40 targets of each type still run their own hooks, although the script keeps only the targets | Hold the hook in a registry reference (lua_ref), or in a table that the collector marks. A raw pointer in a C++ map does not keep a Luau object alive |
| hooks an engine function | Strict | a saved game.IsLoaded runs the hook with game as its argument, and the original still gives a boolean | Engine methods are C closures with upvalues and a continuation, and Roblox keeps c.f and c.cont encoded in memory. Use the accessors of the client to read and write them |
| a waiting call survives a garbage collection | Strict | a call that waits in the target during the hook and a garbage collection still ends with its old values | The collector marks the closures on a stack, but it does not mark ci->p. Keep a reference to the old proto or to the original until no CallInfo uses it. Freed code crashes the client |
| endless recursion ends in an error | Strict | a hook that calls its own target raises an error that pcall can catch | Enter the hook with lua_call or lua_pcall, so the VM counts the nested C calls and raises an error at its limit. A direct native call overflows the stack of the process |
| the source line of a hooked function runs again | Strict | code that creates the same function again after the hook goes on without damage | DUPCLOSURE uses nupvalues of the shared closure to skip the CAPTURE instructions. If the hook changed nupvalues, the VM continues at a wrong instruction. Never change that field |
<!-- checks:end -->

## See also

- [`restorefunction`](restorefunction.md): removes every hook from a function, so it runs its first original code again
- [`isfunctionhooked`](isfunctionhooked.md): tells whether a function has a hook at this moment
- [`hookmetamethod`](hookmetamethod.md): replaces a metamethod of an object, and returns a function that still runs the original metamethod
- [`newcclosure`](newcclosure.md): wraps a Luau function in a C closure that behaves the same
- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`oth.hook`](../Threads/oth.hook.md): hooks a C function so that the hook runs on its own thread and not on the thread of the caller
