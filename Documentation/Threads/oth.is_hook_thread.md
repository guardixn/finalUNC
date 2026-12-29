# oth.is_hook_thread

Tells whether the current thread runs a hook from `oth.hook`. A function that both a hook and normal code use can ask it where it runs.

**Extended** | Threads | Also named `oth.ishookthread`

## Syntax

```luau
oth.is_hook_thread(): boolean
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsHook` | `boolean` | `true` in a hook from `oth.hook`, otherwise `false` |

## Behavior

- The result is `false` on every normal thread, before and after a hooked call.
- The result is `true` in the hook.
- A hook from `hookfunction` does not count.
- An error in the hook does not change the result on other threads.

## Errors

`oth.is_hook_thread` raises no errors.

## Example

```luau
local Target = newcclosure(function()
end)

local Original = oth.hook(Target, function()
    print(oth.is_hook_thread()) --> true
end)

print(oth.is_hook_thread()) --> false
Target()
oth.unhook(Target, Original)
print(oth.is_hook_thread()) --> false
```

## Notes for executor developers

Keep the state for each `lua_State`. A map from the hook thread to its call data works, and so does a field in the extra space of the thread.

- **No global flag.** While a hook runs or waits, other threads can run too. They then read `true`.
- **The error path.** `lua_error` skips the code after the call. A flag that you clear there stays set. With one entry for each thread, nothing needs to be cleared on the caller.
- **Remove dead threads.** Luau can use the same address again for a new thread.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| is false outside a hook | Core | exactly false on a normal thread | Push a boolean with lua_pushboolean. Return false if the current lua_State is not in your list of hook threads |
| is true in the hook | Core | exactly true while the hook runs | Mark the new thread before you start the hook on it, and read the mark of the current lua_State |
| is false after the call | Core | exactly false on the calling thread when the hooked call is done | Keep the mark on the hook thread. A global flag, or a mark on the calling thread, stays set too long |
| is false on another thread during the hook | Strict | exactly false on a coroutine from before the hook that runs while the hook runs | Read the state of the current lua_State (L). A global flag or a counter of active hooks is true for every thread while one hook runs |
| is false after an error in the hook | Strict | exactly false on the calling thread and on a new thread when the hook stopped with an error | An error skips the code that clears a flag. Keep the state for each lua_State, or clear it also on the error path |
<!-- checks:end -->

## See also

- [`oth.hook`](oth.hook.md): hooks a C function so that the hook runs on its own thread and not on the thread of the caller
- [`oth.get_original_thread`](oth.get_original_thread.md): inside a hook from oth.hook, returns the thread that called the hooked function
