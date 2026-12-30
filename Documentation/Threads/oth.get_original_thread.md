# oth.get_original_thread

Inside a hook from `oth.hook`, returns the thread that called the hooked function. The hook runs on a thread of its own, so this is the only way to find the caller and its script.

**Extended** | [Threads](../README.md#threads) | Also named `oth.getoriginalthread`

## Syntax

```luau
oth.get_original_thread(): thread?
```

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

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Caller` | `thread?` | The thread of the caller, or `nil` outside a hook |

## Behavior

- In the hook, the result is the thread that called the target. It is not the hook thread and not the thread that installed the hook.
- Each call has its own caller.
- Outside a hook the result is `nil`, also after a hook stopped with an error.

Use the thread with functions such as `getscriptfromthread` to find the script that made the call.

## How to build it

The C entry function gets the `lua_State` of the caller as its argument. Save it in the data of the hook thread. This function reads the data of the current thread and pushes the saved thread with `lua_pushthread` and `lua_xmove`.

- **Save it for each call.** A value from the time of `oth.hook` is the thread that installed the hook.
- **Do not return the main thread.** `lua_mainthread` is never the caller.
- **Clear it.** After the call or after an error, no thread outside a hook may see the old caller.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"oth.get_original_thread"}}
```

**Core checks (2)**

<details>
<summary>returns the calling thread</summary>

**Expected:** in the hook, the result is the thread of the check that called the target

**How to fix:** Save the lua\_State that called the C function when your entry function starts, and push that thread. The current thread is the hook thread

</details>
<details>
<summary>follows each caller</summary>

**Expected:** two threads that call the target each see themselves

**How to fix:** Save the caller for each call. Do not return the main thread of the script or the thread that installed the hook

</details>

**Edge cases (4)**

<details>
<summary>keeps the caller during another hooked call</summary>

**Expected:** a hook that calls a second hooked function still gets its own caller after that call

**How to fix:** Save the caller with each hook thread. One global variable has the wrong thread, or nil, after a hooked call inside a hook

</details>
<details>
<summary>finds a thread of the game</summary>

**Expected:** when a script of the game calls the target, the result is the thread of that script

**How to fix:** Save the lua\_State of each call. A saved thread of the executor is wrong for calls of the game, and scripts use this thread to find the script that called

</details>
<details>
<summary>is nil outside a hook</summary>

**Expected:** nil before a hooked call and after it

**How to fix:** Return nil if the current lua\_State is not a hook thread. Do not keep the last caller in a global variable

</details>
<details>
<summary>is nil after an error in the hook</summary>

**Expected:** nil on the calling thread when the hook stopped with an error

**How to fix:** Remove the saved caller also on the error path, or keep it with the hook thread

</details>
<!-- checks:end -->

## See also

- [`oth.hook`](oth.hook.md): hooks a C function so that the hook runs on its own thread and not on the thread of the caller
- [`oth.is_hook_thread`](oth.is_hook_thread.md): tells if the current thread runs a hook from oth.hook
- [`getscriptfromthread`](../Scripts/getscriptfromthread.md): returns the script that a thread belongs to
