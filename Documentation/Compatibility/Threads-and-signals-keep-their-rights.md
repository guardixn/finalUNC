# Threads and signals keep their rights

Code of a script often starts later, in a new thread or for an event. It must have the same identity and the same access to Roblox methods as the script that made it.

**Extended** | Compatibility | no global function

## Syntax

```luau
task.spawn(Function)
Signal:Connect(Function)
Bindable.OnInvoke = Function
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Function` | `(...any) -> ...any` | A function of your script that Roblox starts |

## Returns

Nothing is returned. The rights of the running thread are the result: the number from `getthreadidentity`, and whether a method for Roblox scripts works.

## Behavior

| How the code starts | Rights |
| --- | --- |
| `task.spawn`, `task.defer`, `task.delay`, `coroutine.wrap` | Those of the thread that calls them |
| `Connect`, `Once` | Those of the thread that connected the function |
| `Wait` | The waiting thread keeps its own |
| `OnInvoke` | Those of the thread that set the callback, also when a game script calls `Invoke` |

- finalUNC compares with the rights of its own script. No certain number is required, because executors start scripts with different identities.
- To test the access, it writes `OnTopOfCoreBlur` of a new ScreenGui, which only Roblox scripts may do.
- If the script starts without these rights, finalUNC first calls `setthreadidentity(8)`. New threads must get the new rights too.
- A real game script calls the callback: a script of the finalUNC lobby, or the default camera script in other games.
- The function from `coroutine.finally` also runs for a thread that waited in an executor function, such as `readfileasync`. Roblox does this for the threads that it continues.
- Events that an executor function starts, such as `WebSocket` messages, are tested on the page of that function.

## Errors

None. If the script itself has no special rights and no identity function, the checks are skipped.

## Example

```luau
local Bindable = Instance.new("BindableFunction")

Bindable.OnInvoke = function()
    return getthreadidentity()
end

local Own = getthreadidentity()

task.spawn(function()
    setthreadidentity(2)
    print(Bindable:Invoke() == Own) --> true
end)
```

## Notes for executor developers

1. Set the identity and the capabilities on the script thread before its first line runs. Connections keep the rights of the moment when they are made.
2. Let new threads copy both from their parent, in the `userthread` callback of Luau.
3. Keep both values in the data of each thread, never in a global variable.
4. After a wait, check that the capabilities still belong to the thread that continues.
5. Continue a waiting thread through the task scheduler of Roblox. If you call `lua_resume` yourself, use `lua_hasfinalizers` and `lua_pushfinalizerfunction` when the thread ends.

> [!NOTE]
> Remote spies depend on the last row of the table. Their hook runs on a game thread, and it sends the work to an `OnInvoke` callback with the rights of the executor.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| new threads have the rights of the script | Core | the identity and the access to Roblox methods are the same in task.spawn, task.defer, task.delay and coroutine.wrap | Copy the identity and the capabilities from the parent thread in the userthread callback of Luau. A new lua_State without them gets the rights of a game script |
| event functions have the rights of the script | Core | the identity and the access to Roblox methods are the same in Connect, Once, after Wait and in a function that Roblox calls on each frame | Roblox starts each event function in a new thread from the thread that connected it. Set the identity and the capabilities on your script thread before it runs its first line, not after it |
| an event function keeps its rights after a wait | Strict | the identity and the access to Roblox methods are still the same after task.wait in an event function | Keep the identity in the data of the thread and set the capabilities each time the thread continues. A global value belongs to the thread that ran last |
| a callback keeps its rights when a game script calls it | Strict | OnInvoke and a connected function have the rights of the script that made them, also if the caller has only identity 2 | Take the rights from the thread that set the callback, not from the thread that calls Invoke or Fire. Remote spies call their own BindableFunction from the thread of the game and need this |
| coroutine.finally works after a wait in an executor function | Strict | the function from coroutine.finally gets finished and the result of a thread that waited in readfileasync or request | Continue the thread with the task scheduler of Roblox, which calls the function by itself. If you call lua_resume yourself, ask lua_hasfinalizers when the thread ends, and run the function that lua_pushfinalizerfunction gives |
<!-- checks:end -->

## See also

- [getthreadidentity](../Reflection/getthreadidentity.md): reads the identity
- [checkcaller](../Closures/checkcaller.md): tells who runs the code
- [Identity stays with its thread](../Vulnerabilities/Identity-stays-with-its-thread.md): the opposite direction: a game thread must not get rights
