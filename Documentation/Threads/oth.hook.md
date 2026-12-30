# oth.hook

Hooks a C function and runs the hook on its own thread. The stack of the caller does not show the hook, so a function that inspects the stack does not find it.

**Extended** | [Threads](../README.md#threads)

## Syntax

```luau
oth.hook(Target: (...any) -> ...any, Hook: (...any) -> ...any, Filter: Filter?): (...any) -> ...any
```

## Example

```luau
local Target = newcclosure(function(Value)
    return Value * 2
end)

local Original
Original = oth.hook(Target, function(Value)
    return Original(Value) + 1
end)

print(Target(10)) --> 21

oth.unhook(Target, Original)
print(Target(10)) --> 20
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | A C function, such as a metamethod of `game` or a result of `newcclosure` |
| `Hook` | `(...any) -> ...any` | A Luau function that runs in place of the target |
| `Filter` | `Filter?` | A [call filter](../Closures/getfilter.md). Only calls that it matches run the hook. Lynx and Madium have this parameter. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Original` | `(...any) -> ...any` | Continues to the behavior from before this call. Give it to `oth.unhook` to remove the hook. |

## Behavior

- A call of the target runs the hook with all arguments, and the caller gets all results. `nil` values keep their place.
- `coroutine.running` in the hook gives the hook thread and not the caller. Use `oth.get_original_thread` to get the caller.
- With two hooks on one target, the newest hook runs first. Its returned function continues to the older hook.
- An error in the hook reaches the caller.
- `checkcaller` in the hook answers for the caller, and the hook has the rights of the calling thread.

Most executors reject a Luau function as the target and a C function as the hook. Potassium does not document this limit, so finalUNC does not check it. It is also not defined if the hook can yield.

## Errors

| When | What happens |
| --- | --- |
| `Target` is a Luau function, or `Hook` is a C function | An error on executors that document this limit |
| `Hook` raises an error | The caller of `Target` gets the error |

## How to build it

Replace `c.f` and `c.cont` of the target with your own entry function. The entry function does these steps:

1. Make a thread with `lua_newthread`. Keep it on the stack of the caller, so that the garbage collector cannot free it.
2. Copy the extra space of the caller (identity, capabilities, script) and the globals (`L->gt`) to the new thread.
3. Move the arguments with `lua_xmove` and run the hook with `lua_resume`.
4. Move all results back. If the status is an error, move the error value and call `lua_error` on the caller.

> [!WARNING]
> Common mistakes:
>
> - **An alias of `hookfunction`.** The hook then runs on the thread of the caller, and all other `oth` functions give a wrong answer.
> - **A copy after the patch.** Copy `c.f`, `c.cont` and the upvalues first. If not, the original leads back to the hook.
> - **Lost `nil` values.** Use `lua_gettop` to count the values.
> - **Fast builtins.** Luau runs functions such as `math.abs` without a call when the environment is safe. No hook can see these calls. Test with a function from `newcclosure`.

finalUNC also hooks `string.reverse` and calls `Text:reverse()`. The VM takes this function from the metatable of strings, so only a change of the `Closure` reaches the call. The other `oth` functions are tested only after this proof.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"oth.hook"}}
```

**Core checks (4)**

<details>
<summary>the VM runs the hook</summary>

**Expected:** with a hook on string.reverse, Text:reverse() gives the result of the hook, and the original still reverses text

**How to fix:** For Text:reverse(), the VM reads the function from the metatable of strings, which no script can change. Only a change of c.f in the Closure object reaches this call

</details>
<details>
<summary>runs the hook</summary>

**Expected:** a call of the target gives its arguments to the hook and returns the results of the hook

**How to fix:** Replace c.f of the target. Make a thread with lua\_newthread, move the arguments with lua\_xmove, run the hook there and move the results back

</details>
<details>
<summary>uses another thread</summary>

**Expected:** coroutine.running in the hook gives a thread that is not the caller

**How to fix:** Do not make oth.hook an alias of hookfunction. The hook must run on a thread from lua\_newthread, so its frames are not on the stack of the caller

</details>
<details>
<summary>returns the original</summary>

**Expected:** the returned function runs the unhooked function, also from inside the hook

**How to fix:** Copy c.f, c.cont and the upvalues of the target to a new C closure before you patch the target, and return the copy

</details>

**Edge cases (6)**

<details>
<summary>keeps nil values</summary>

**Expected:** nil arguments and nil results keep their place, and their number stays the same

**How to fix:** Move lua\_gettop values to the hook thread, call with LUA\_MULTRET, and move lua\_gettop values back

</details>
<details>
<summary>runs the newest hook first</summary>

**Expected:** with two hooks, the original of the second hook is the first hook

**How to fix:** Keep a list of hooks for each target. The function that you return must continue with the next older hook, and only the last one runs the C function

</details>
<details>
<summary>gives an error of the hook to the caller</summary>

**Expected:** an error in the hook reaches the pcall around the target, and the next call works

**How to fix:** Check the status of lua\_resume. If it is an error, move the error value to the caller and call lua\_error there

</details>
<details>
<summary>keeps the answer of checkcaller</summary>

**Expected:** checkcaller in the hook is true when a script of the executor calls the target

**How to fix:** Copy the extra space of the caller (identity, capabilities and the executor marker) to the hook thread before you start it

</details>
<details>
<summary>keeps the rights of the script</summary>

**Expected:** a call that a thread of your script may make, such as Folder:GetDebugId(), also works in the hook

**How to fix:** lua\_newthread gives a thread without your identity. Copy the identity and the capabilities of the calling thread to it before you start the hook

</details>
<details>
<summary>a call filter limits the hook</summary>

**Expected:** with a filter as the third argument, only calls that match run the hook. An executor without this argument skips the check

**How to fix:** Evaluate the filter on the calling thread, before you make the hook thread. A call that does not match goes to the next older hook or to the original

</details>
<!-- checks:end -->

## See also

- [`oth.unhook`](oth.unhook.md): removes a hook that oth.hook made
- [`oth.is_hooked`](oth.is_hooked.md): tells whether a function has a hook from oth.hook
- [`oth.get_original_thread`](oth.get_original_thread.md): inside a hook from oth.hook, returns the thread that called the hooked function
- [`oth.get_root_callback`](oth.get_root_callback.md): inside a hook from oth.hook, returns a function that runs the unhooked original
- [`hookfunction`](../Closures/hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
- [`getfilter`](../Closures/getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
