# makeunhookable

Protects a function, so that `hookfunction` cannot replace it. Scripts use it for their own checks, which another script should not be able to turn off.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
makeunhookable(Target: (...any) -> ...any): ()
```

## Example

```luau
local function IsAllowed()
    return false
end

makeunhookable(IsAllowed)
pcall(hookfunction, IsAllowed, function()
    return true
end)

print(IsAllowed()) --> false
print(isunhookable(IsAllowed)) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to protect |

## Behavior

- `hookfunction` on the function has no effect. It can raise an error or do nothing.
- The function itself works as before.
- Only this function is protected. Other functions from the same source line still accept a hook.

> [!NOTE]
> There is no function that removes the protection. Do not use it on functions of the game.

Wave documents this function. Its docs do not say what `hookfunction` does with a protected function, so finalUNC accepts an error and also a call without an effect.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function | An error |

## How to build it

1. Keep a set with the `Closure` pointers of all protected functions. Remove an entry when the collector frees the closure, because a new closure can get the same address.
2. Look in this set at the start of `hookfunction`, before the first change. Raise an error, so the script knows that the hook failed.
3. Do the same in `hookmetamethod` and `oth.hook`. If they call your `hookfunction`, one check is enough.

finalUNC first proves that `hookfunction` changes other functions. Without this proof, a function that stays the same says nothing about the protection.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"makeunhookable"}}
```

**Core checks (1)**

<details>
<summary>stops a hook</summary>

**Expected:** hookfunction raises an error or does nothing, and the function keeps its old behavior

**How to fix:** Put the Closure in a set, and look there in hookfunction before the first change. Check it in every function that can install a hook

</details>

**Edge cases (2)**

<details>
<summary>leaves other functions alone</summary>

**Expected:** a second function from the same source line still accepts a hook

**How to fix:** Use the Closure pointer as the key. A mark on the proto or on the C function protects too many functions

</details>
<details>
<summary>refuses values that are not functions</summary>

**Expected:** a number, a string, a table and nil raise an error

**How to fix:** Check the argument with luaL\_checktype(L, 1, LUA\_TFUNCTION)

</details>
<!-- checks:end -->

## See also

- [`isunhookable`](isunhookable.md): tells whether makeunhookable protects a function from hooks
- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
- [`isfunctionhooked`](isfunctionhooked.md): tells whether a function has a hook at this moment
