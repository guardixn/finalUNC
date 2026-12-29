# oth.get_root_callback

Inside a hook from `oth.hook`, returns a function that runs the unhooked original. It skips all other hooks on the same target.

**Extended** | Threads | Also named `oth.getrootcallback`

## Syntax

```luau
oth.get_root_callback(): ((...any) -> ...any)?
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Root` | `((...any) -> ...any)?` | The original function, or `nil` outside a hook |

## Behavior

- The function runs the original C function with the arguments that you give.
- It skips every hook. With two hooks, the function from `oth.hook` continues to the older hook, but the root function does not.
- Each hooked function has its own root function.
- Outside a hook the result is `nil`. The Synapse V3 docs do not describe this case.

## Errors

The function raises no errors. On Velocity it needs the hooked function as its argument.

## Example

```luau
local Target = newcclosure(function()
    return "original"
end)

local First = oth.hook(Target, function()
    return "first hook"
end)

local Second
Second = oth.hook(Target, function()
    local Root = oth.get_root_callback()

    return `{Second()}, {Root()}`
end)

print(Target()) --> first hook, original

oth.unhook(Target, Second)
oth.unhook(Target, First)
```

## Notes for executor developers

Save one copy of the C closure before the first hook, and keep it next to the hook list. Return that copy.

- **Not the next hook.** The result of `oth.hook` is the next older layer. The root is always the C function.
- **Not the target.** The target is patched, so a call of it runs the hooks again.
- **Not a global.** Find the target through the current hook thread. Two hooked functions can be active at the same time.
- **Return `nil`** if the current thread is not a hook thread.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| returns the original in the hook | Core | the function runs the unhooked function with the arguments that it gets | Save a copy of the C closure before the first hook, and return that copy. The patched closure would run the hook again |
| skips every hook | Strict | with two hooks, the root function of the newer hook does not run the older hook | Keep the first original apart from the hook list. The next older hook is the result of oth.hook, not the root |
| is nil outside a hook | Strict | nil before a hooked call and after it | Return nil if the current lua_State is not a hook thread. Do not keep the last target in a global variable |
| finds the target of this hook | Strict | two hooked functions each give their own original, also when one hook calls the other function first | Store the target with each hook thread. One saved original for all hooks gives the wrong function, or nil after a hooked call inside a hook |
<!-- checks:end -->

## See also

- [`oth.hook`](oth.hook.md): hooks a C function so that the hook runs on its own thread and not on the thread of the caller
- [`oth.unhook`](oth.unhook.md): removes a hook that oth.hook made
- [`oth.get_original_thread`](oth.get_original_thread.md): inside a hook from oth.hook, returns the thread that called the hooked function
