# getscriptfromthread

Returns the script that a thread belongs to. In a hook, `getscriptfromthread(coroutine.running())` names the script that made the call.

**Standard** | Scripts

## Syntax

```luau
getscriptfromthread(Thread: thread): (BaseScript | ModuleScript)?
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Thread` | `thread` | The thread to look up. It can run or wait |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Script` | `(BaseScript \| ModuleScript)?` | The script of the thread, or `nil` if no script owns it |

## Behavior

- A thread of the executor gives `nil`. This includes coroutines and `task.spawn` threads of your code.
- The function reads the reference that the engine stores for the thread. If the script changes its global `script`, the result stays the same.
- The reference is weak. After the script is collected, the result is `nil`.
- No source defines a call without an argument.

## Errors

| When | What happens |
| --- | --- |
| The argument is not a thread | An error |

## Example

```luau
print(getscriptfromthread(coroutine.running())) -- nil

local Animate = game:GetService("Players").LocalPlayer.Character.Animate

print(getscriptfromthread(getscriptthread(Animate)) == Animate) -- true
```

## Notes for executor developers

1. Check the argument with `luaL_checktype(L, 1, LUA_TTHREAD)`.
2. Read the state with `lua_tothread(L, 1)`. `L` itself is the thread of the caller.
3. Lock the weak script reference in the data behind `lua_State.userdata`, push the instance, and release the lock.

> [!WARNING]
> Do not read `script` from `lua_State.gt`. This table belongs to the script. Game code can empty the field, and executor code can write a false one.

A new thread copies the reference of its parent. If your executor runs under a hidden `LocalScript`, remove the reference from its first thread, or return `nil` for its threads.

## What finalUNC checks

For two checks, a game script calls finalUNC. The thread of this call must give the script, and so must a new coroutine for `print`, which has no Luau function on its stack. In the finalUNC lobby this is the script `Caller`.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| finds the script of a waiting thread | Core | the thread of a LocalScript that waits gives that LocalScript | Take the thread from argument 1 with lua_tothread. Do not use the thread that calls the function |
| finds the script of a running game thread | Core | in a function that a game script calls, coroutine.running() gives this game script | Lock the weak script reference in the data behind lua_State.userdata and push the instance. Threads for connections and render steps have this reference too |
| knows a coroutine that a game script made | Core | a game script makes a coroutine for the C function print. The thread never ran and has no Luau function on its stack, and it still gives the game script | Read the script reference in the data behind lua_State.userdata. A new thread copies it from its parent. A search for a game function on the stack finds nothing here |
| an executor thread has no script | Core | the thread of this check gives nil | Threads of the executor must have no script reference. If your executor uses a hidden LocalScript, return nil for its threads |
| new executor threads have no script | Strict | a coroutine that did not start and a task.spawn thread that waits both give nil | A new thread copies the script reference of its parent. Make sure that the parent thread of the executor has none |
| ignores a false script global | Strict | an executor thread whose global script is a LocalScript still gives nil | Do not read script from lua_State.gt or from the environment of the running function. Any code can write that global |
| ignores changes of the script global | Strict | the result stays the same after the script global is nil and after it is another script | Use the script reference that the engine stores for each thread, not the global with the name script |
| keeps two scripts apart | Strict | the threads of two running scripts give their own scripts | Read the reference of the given thread each time. Do not cache the first result for the global state |
| rejects values that are not threads | Strict | a number and a string raise an error | Check argument 1 with luaL_checktype(L, 1, LUA_TTHREAD). lua_tothread gives a null pointer for other types |
<!-- checks:end -->

## See also

- [`getscriptthread`](getscriptthread.md): the other direction
- [`getcallingscript`](getcallingscript.md): the same question for the running thread
- [`isexecutorthread`](../Threads/isexecutorthread.md): asks only if the thread belongs to the executor
- [`getactorfromthread`](../Actors/getactorfromthread.md): gives the Actor of a thread
