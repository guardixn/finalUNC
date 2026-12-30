# oth.is_hooked

Tells whether a function has a hook from `oth.hook`. Use it when a script turns its hooks on and off and must not install one twice.

**Optional** | [Threads](../README.md#threads) | Also named `oth.ishooked`

## Syntax

```luau
oth.is_hooked(Target: (...any) -> ...any): boolean
```

## Example

```luau
local Target = newcclosure(function()
    return "original"
end)
local Original = oth.hook(Target, function()
    return "hooked"
end)

print(oth.is_hooked(Target)) --> true
oth.unhook(Target, Original)
print(oth.is_hooked(Target)) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to check |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsHooked` | `boolean` | `true` while at least one hook from `oth.hook` is active, otherwise `false` |

## Behavior

- `false` before the first `oth.hook` and after the last `oth.unhook`.
- `true` between them.
- Only the target counts. Another C function stays `false`, also when both have the same native entry function.

Velocity documents it as `oth.ishooked`. Opiumware lists both names. It is not defined if a hook from `hookfunction` counts here.

## How to build it

Look the `Closure` pointer up in the list that `oth.hook` writes. If you keep a list of hooks for each target, an empty list means `false`. The simple way is to remove the entry of the target together with its last hook.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"oth.is_hooked"}}
```

**Core checks (3)**

<details>
<summary>is false without a hook</summary>

**Expected:** exactly false for a C function that nobody hooked

**How to fix:** Look the Closure pointer up in the list that oth.hook writes, and push a boolean

</details>
<details>
<summary>is true with a hook</summary>

**Expected:** exactly true after oth.hook

**How to fix:** Add the target to the list in oth.hook, after the hook is active

</details>
<details>
<summary>is false after the unhook</summary>

**Expected:** exactly false after oth.unhook

**How to fix:** Remove the entry of the target when its last hook is gone. An empty list of hooks must not count as hooked

</details>

**Edge cases (1)**

<details>
<summary>tells two functions apart</summary>

**Expected:** false for a second C function while the first has a hook

**How to fix:** Use the Closure pointer as the key. Two newcclosure functions can have the same native entry function

</details>
<!-- checks:end -->

## See also

- [`oth.hook`](oth.hook.md): hooks a C function so that the hook runs on its own thread and not on the thread of the caller
- [`oth.unhook`](oth.unhook.md): removes a hook that oth.hook made
- [`isfunctionhooked`](../Closures/isfunctionhooked.md): tells whether a function has a hook at this moment
