# checkcaller

Tells whether the code that runs now belongs to the executor. A hook needs it to treat your own calls and the calls of the game differently.

**Standard** | [Closures](../README.md#closures)

## Syntax

```luau
checkcaller(): boolean
```

## Example

```luau
local Original
Original = hookmetamethod(game, "__index", function(Self, Key)
    if not checkcaller() and Key == "WalkSpeed" then
        return 16
    end

    return Original(Self, Key)
end)

print(checkcaller()) --> true
```

Scripts of the game now always read a `WalkSpeed` of 16, and your own scripts still read the real value. Undo the hook with `hookmetamethod(game, "__index", Original)`.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsYours` | `boolean` | `true` if a script of the executor owns the running thread, `false` if the game owns it |

## Behavior

- It is `true` in your script, inside `pcall`, after `task.wait`, and in each thread that your script starts with `task` or `coroutine` functions.
- It is `true` in a function that your script connected to a signal.
- A new thread belongs to the thread that made it. A coroutine of a game script gives `false`, also if it only runs a function of yours.
- In a hook, the result depends on who called the hooked function. It is `true` for your call and `false` for a call from the game, although the hook itself is your code.
- It does not change the thread identity.

Executors differ after `setthreadidentity(2)`. Some decide by the identity and some by the thread.

## How to build it

Make it a property of the thread. Store a mark in the extra space of the `lua_State` when you create the thread of a script, and copy it in the callback `L->global->cb.userthread`. The VM calls it for each new thread and gives you the parent, so it covers `coroutine.create`, `coroutine.wrap` and the `task` functions.

Read the mark from the `lua_State` that the C function gets. If your hook handler runs the hook on another `lua_State`, that thread needs the mark of the caller.

> [!WARNING]
> Common mistakes:
>
> - The function always returns `true`. Hooks then treat each game call as your call.
> - The function looks at the running closure or its environment. A hook is always executor code, so the result is `true` for game calls too.
> - One global flag says that a script runs. It is wrong after the first yield.
> - Only the first thread of each script has the mark.

finalUNC asks on a real thread of the game. In the lobby, a script of the game calls a function for it. In other games, the default camera and control scripts do it for one frame. The function then asks again in a coroutine that has the globals of your script and no function of the game on its stack. Only the mark of the thread gives the correct answer there.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"checkcaller"}}
```

**Core checks (7)**

<details>
<summary>true in your own script</summary>

**Expected:** true for a direct call and for a call inside pcall

**How to fix:** Mark the thread of each script when you start it, and read the mark from the lua\_State of the call. Push a boolean

</details>
<details>
<summary>true after a wait</summary>

**Expected:** true after task.wait, when the scheduler of the game resumed the thread

**How to fix:** Store the mark on the thread. A global flag that you set while a script starts is wrong after the first yield

</details>
<details>
<summary>true in task.spawn</summary>

**Expected:** true in a new thread that your script starts with task.spawn

**How to fix:** Copy the mark to child threads. The callback L-\>global-\>cb.userthread runs for each new thread and gives you its parent

</details>
<details>
<summary>true in a hook when you call</summary>

**Expected:** a hook sees true when your own script calls the hooked function

**How to fix:** Ask about the lua\_State that runs the hook. If your C handler runs the hook on another thread, that thread needs the mark of the caller

</details>
<details>
<summary>false when the game calls</summary>

**Expected:** a function of your script sees false when a script of the game calls it, as in a hook

**How to fix:** Decide by the thread and not by the running function. A hook is always executor code, so its proto or its environment tells you nothing about the caller

</details>
<details>
<summary>a new thread belongs to its maker</summary>

**Expected:** in a coroutine that only runs a function of your script, true if your script made the coroutine, and false if a script of the game made it

**How to fix:** Copy the mark from the parent thread in the callback L-\>global-\>cb.userthread. Do not look for functions of the game on the stack or in the globals of the thread

</details>
<details>
<summary>true in a signal callback</summary>

**Expected:** true in a function that your script connected to RunService.Heartbeat, which the engine calls

**How to fix:** The engine runs the callback on another thread than the one that called Connect. Copy the mark from the parent thread in the userthread callback of the VM. Do not look for the thread that resumed the callback, because there is none

</details>

**Edge cases (4)**

<details>
<summary>true in other new threads</summary>

**Expected:** true in coroutine.create, coroutine.wrap, task.defer and task.delay

**How to fix:** Copy the mark in the userthread callback of the VM, because it runs for all these functions. A hook on task.spawn alone misses the others

</details>
<details>
<summary>stays true in many threads</summary>

**Expected:** 20 threads that wait at the same time get true each of five times

**How to fix:** Do not keep only the last started thread. Each thread needs its own mark, for example in its thread userdata

</details>
<details>
<summary>keeps the thread identity</summary>

**Expected:** getthreadidentity gives the same number before and after the call

**How to fix:** Only read the thread data. Do not change the identity to find out who calls

</details>
<details>
<summary>true again after the game called your function</summary>

**Expected:** false while a game script runs your function, and true in your own thread directly after that

**How to fix:** Ask about the thread of each call. One flag for all threads keeps the answer of the last call, and then your own calls look like calls of the game

</details>
<!-- checks:end -->

## See also

- [`hookmetamethod`](hookmetamethod.md): replaces a metamethod of an object, and returns a function that still runs the original metamethod
- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
- [`isexecutorthread`](../Threads/isexecutorthread.md): tells if a thread belongs to the executor and not to a script of the game
- [`CallerFilter.new`](CallerFilter.new.md): makes a call filter that matches calls of the executor, or calls of the game
