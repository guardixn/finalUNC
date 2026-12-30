# getscriptfromthread

Returns the script that a thread belongs to. In a hook, `getscriptfromthread(coroutine.running())` names the script that made the call.

**Standard** | [Scripts](../README.md#scripts)

## Syntax

```luau
getscriptfromthread(Thread: thread): (BaseScript | ModuleScript)?
```

## Example

```luau
print(getscriptfromthread(coroutine.running())) -- nil

local Animate = game:GetService("Players").LocalPlayer.Character.Animate

print(getscriptfromthread(getscriptthread(Animate)) == Animate) -- true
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

## How to build it

1. Check the argument with `luaL_checktype(L, 1, LUA_TTHREAD)`.
2. Read the state with `lua_tothread(L, 1)`. `L` itself is the thread of the caller.
3. Lock the weak script reference in the data behind `lua_State.userdata`, push the instance, and release the lock.

> [!WARNING]
> Do not read `script` from `lua_State.gt`. This table belongs to the script. Game code can empty the field, and executor code can write a false one.

A new thread copies the reference of its parent. If your executor runs under a hidden `LocalScript`, remove the reference from its first thread, or return `nil` for its threads.

## What finalUNC checks

For two checks, a game script calls finalUNC. The thread of this call must give the script, and so must a new coroutine for `print`, which has no Luau function on its stack. In the finalUNC lobby this is the script `Caller`.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getscriptfromthread"}}
```

**Core checks (4)**

<details>
<summary>finds the script of a waiting thread</summary>

**Expected:** the thread of a LocalScript that waits gives that LocalScript

**How to fix:** Take the thread from argument 1 with lua\_tothread. Do not use the thread that calls the function

</details>
<details>
<summary>finds the script of a running game thread</summary>

**Expected:** in a function that a game script calls, coroutine.running() gives this game script

**How to fix:** Lock the weak script reference in the data behind lua\_State.userdata and push the instance. Threads for connections and render steps have this reference too

</details>
<details>
<summary>knows a coroutine that a game script made</summary>

**Expected:** a game script makes a coroutine for the C function print. The thread never ran and has no Luau function on its stack, and it still gives the game script

**How to fix:** Read the script reference in the data behind lua\_State.userdata. A new thread copies it from its parent. A search for a game function on the stack finds nothing here

</details>
<details>
<summary>an executor thread has no script</summary>

**Expected:** the thread of this check gives nil

**How to fix:** Threads of the executor must have no script reference. If your executor uses a hidden LocalScript, return nil for its threads

</details>

**Edge cases (5)**

<details>
<summary>new executor threads have no script</summary>

**Expected:** a coroutine that did not start and a task.spawn thread that waits both give nil

**How to fix:** A new thread copies the script reference of its parent. Make sure that the parent thread of the executor has none

</details>
<details>
<summary>ignores a false script global</summary>

**Expected:** an executor thread whose global script is a LocalScript still gives nil

**How to fix:** Do not read script from lua\_State.gt or from the environment of the running function. Any code can write that global

</details>
<details>
<summary>ignores changes of the script global</summary>

**Expected:** the result stays the same after the script global is nil and after it is another script

**How to fix:** Use the script reference that the engine stores for each thread, not the global with the name script

</details>
<details>
<summary>keeps two scripts apart</summary>

**Expected:** the threads of two running scripts give their own scripts

**How to fix:** Read the reference of the given thread each time. Do not cache the first result for the global state

</details>
<details>
<summary>rejects values that are not threads</summary>

**Expected:** a number and a string raise an error

**How to fix:** Check argument 1 with luaL\_checktype(L, 1, LUA\_TTHREAD). lua\_tothread gives a null pointer for other types

</details>
<!-- checks:end -->

## See also

- [`getscriptthread`](getscriptthread.md): the other direction
- [`getcallingscript`](getcallingscript.md): the same question for the running thread
- [`isexecutorthread`](../Threads/isexecutorthread.md): asks only if the thread belongs to the executor
- [`getactorfromthread`](../Actors/getactorfromthread.md): gives the Actor of a thread
