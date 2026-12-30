# oth.is_hook_thread

Tells whether the current thread runs a hook from `oth.hook`. A function that both a hook and normal code use can ask it where it runs.

**Extended** | [Threads](../README.md#threads) | Also named `oth.ishookthread`

## Syntax

```luau
oth.is_hook_thread(): boolean
```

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

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsHook` | `boolean` | `true` in a hook from `oth.hook`, otherwise `false` |

## Behavior

- The result is `false` on every normal thread, before and after a hooked call.
- The result is `true` in the hook.
- A hook from `hookfunction` does not count.
- An error in the hook does not change the result on other threads.

## How to build it

Keep the state for each `lua_State`. A map from the hook thread to its call data works, and so does a field in the extra space of the thread.

- **No global flag.** While a hook runs or waits, other threads can run too. They then read `true`.
- **The error path.** `lua_error` skips the code after the call. A flag that you clear there stays set. With one entry for each thread, nothing needs to be cleared on the caller.
- **Remove dead threads.** Luau can use the same address again for a new thread.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"oth.is_hook_thread"}}
```

**Core checks (3)**

<details>
<summary>is false outside a hook</summary>

**Expected:** exactly false on a normal thread

**How to fix:** Push a boolean with lua\_pushboolean. Return false if the current lua\_State is not in your list of hook threads

</details>
<details>
<summary>is true in the hook</summary>

**Expected:** exactly true while the hook runs

**How to fix:** Mark the new thread before you start the hook on it, and read the mark of the current lua\_State

</details>
<details>
<summary>is false after the call</summary>

**Expected:** exactly false on the calling thread when the hooked call is done

**How to fix:** Keep the mark on the hook thread. A global flag, or a mark on the calling thread, stays set too long

</details>

**Edge cases (2)**

<details>
<summary>is false on another thread during the hook</summary>

**Expected:** exactly false on a coroutine from before the hook that runs while the hook runs

**How to fix:** Read the state of the current lua\_State (L). A global flag or a counter of active hooks is true for every thread while one hook runs

</details>
<details>
<summary>is false after an error in the hook</summary>

**Expected:** exactly false on the calling thread and on a new thread when the hook stopped with an error

**How to fix:** An error skips the code that clears a flag. Keep the state for each lua\_State, or clear it also on the error path

</details>
<!-- checks:end -->

## See also

- [`oth.hook`](oth.hook.md): hooks a C function so that the hook runs on its own thread and not on the thread of the caller
- [`oth.get_original_thread`](oth.get_original_thread.md): inside a hook from oth.hook, returns the thread that called the hooked function
