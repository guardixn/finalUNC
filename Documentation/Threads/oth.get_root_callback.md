# oth.get_root_callback

Inside a hook from `oth.hook`, returns a function that runs the unhooked original. It skips all other hooks on the same target.

**Extended** | [Threads](../README.md#threads) | Also named `oth.getrootcallback`

## Syntax

```luau
oth.get_root_callback(): ((...any) -> ...any)?
```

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

## How to build it

Save one copy of the C closure before the first hook, and keep it next to the hook list. Return that copy.

- **Not the next hook.** The result of `oth.hook` is the next older layer. The root is always the C function.
- **Not the target.** The target is patched, so a call of it runs the hooks again.
- **Not a global.** Find the target through the current hook thread. Two hooked functions can be active at the same time.
- **Return `nil`** if the current thread is not a hook thread.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"oth.get_root_callback"}}
```

**Core checks (1)**

<details>
<summary>returns the original in the hook</summary>

**Expected:** the function runs the unhooked function with the arguments that it gets

**How to fix:** Save a copy of the C closure before the first hook, and return that copy. The patched closure would run the hook again

</details>

**Edge cases (3)**

<details>
<summary>skips every hook</summary>

**Expected:** with two hooks, the root function of the newer hook does not run the older hook

**How to fix:** Keep the first original apart from the hook list. The next older hook is the result of oth.hook, not the root

</details>
<details>
<summary>is nil outside a hook</summary>

**Expected:** nil before a hooked call and after it

**How to fix:** Return nil if the current lua\_State is not a hook thread. Do not keep the last target in a global variable

</details>
<details>
<summary>finds the target of this hook</summary>

**Expected:** two hooked functions each give their own original, also when one hook calls the other function first

**How to fix:** Store the target with each hook thread. One saved original for all hooks gives the wrong function, or nil after a hooked call inside a hook

</details>
<!-- checks:end -->

## See also

- [`oth.hook`](oth.hook.md): hooks a C function so that the hook runs on its own thread and not on the thread of the caller
- [`oth.unhook`](oth.unhook.md): removes a hook that oth.hook made
- [`oth.get_original_thread`](oth.get_original_thread.md): inside a hook from oth.hook, returns the thread that called the hooked function
