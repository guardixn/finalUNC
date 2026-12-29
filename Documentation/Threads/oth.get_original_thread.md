# oth.get_original_thread

Inside a hook from `oth.hook`, returns the thread that called the hooked function. The hook runs on a thread of its own, so this is the only way to find the caller and its script.

**Extended** | Threads | Also named `oth.getoriginalthread`

## Syntax

```luau
oth.get_original_thread(): thread?
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Caller` | `thread?` | The thread of the caller, or `nil` outside a hook |

## Behavior

- In the hook, the result is the thread that called the target. It is not the hook thread and not the thread that installed the hook.
- Each call has its own caller.
- Outside a hook the result is `nil`, also after a hook stopped with an error.

Use the thread with functions such as `getscriptfromthread` to find the script that made the call.

## Errors

`oth.get_original_thread` raises no errors.

## Example

```luau
local Target = newcclosure(function()
end)

local Caller = coroutine.running()

local Original = oth.hook(Target, function()
    print(oth.get_original_thread() == Caller) --> true
    print(coroutine.running() == Caller) --> false
end)

Target()
oth.unhook(Target, Original)
print(oth.get_original_thread()) --> nil
```

## Notes for executor developers

The C entry function gets the `lua_State` of the caller as its argument. Save it in the data of the hook thread. This function reads the data of the current thread and pushes the saved thread with `lua_pushthread` and `lua_xmove`.

- **Save it for each call.** A value from the time of `oth.hook` is the thread that installed the hook.
- **Do not return the main thread.** `lua_mainthread` is never the caller.
- **Clear it.** After the call or after an error, no thread outside a hook may see the old caller.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns the calling thread | Core | in the hook, the result is the thread of the check that called the target | Save the lua_State that called the C function when your entry function starts, and push that thread. The current thread is the hook thread |
| follows each caller | Core | two threads that call the target each see themselves | Save the caller for each call. Do not return the main thread of the script or the thread that installed the hook |
| keeps the caller during another hooked call | Strict | a hook that calls a second hooked function still gets its own caller after that call | Save the caller with each hook thread. One global variable has the wrong thread, or nil, after a hooked call inside a hook |
| finds a thread of the game | Strict | when a script of the game calls the target, the result is the thread of that script | Save the lua_State of each call. A saved thread of the executor is wrong for calls of the game, and scripts use this thread to find the script that called |
| is nil outside a hook | Strict | nil before a hooked call and after it | Return nil if the current lua_State is not a hook thread. Do not keep the last caller in a global variable |
| is nil after an error in the hook | Strict | nil on the calling thread when the hook stopped with an error | Remove the saved caller also on the error path, or keep it with the hook thread |
<!-- checks:end -->

## See also

- [`oth.hook`](oth.hook.md): hooks a C function so that the hook runs on its own thread and not on the thread of the caller
- [`oth.is_hook_thread`](oth.is_hook_thread.md): tells if the current thread runs a hook from oth.hook
- [`getscriptfromthread`](../Scripts/getscriptfromthread.md): returns the script that a thread belongs to
