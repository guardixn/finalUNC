# oth.is_hooked

Tells whether a function has a hook from `oth.hook`. Use it when a script turns its hooks on and off and must not install one twice.

**Optional** | Threads | Also named `oth.ishooked`

## Syntax

```luau
oth.is_hooked(Target: (...any) -> ...any): boolean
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

## Errors

The public docs do not define errors.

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

## Notes for executor developers

Look the `Closure` pointer up in the list that `oth.hook` writes. If you keep a list of hooks for each target, an empty list means `false`. The simple way is to remove the entry of the target together with its last hook.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| is false without a hook | Core | exactly false for a C function that nobody hooked | Look the Closure pointer up in the list that oth.hook writes, and push a boolean |
| is true with a hook | Core | exactly true after oth.hook | Add the target to the list in oth.hook, after the hook is active |
| is false after the unhook | Core | exactly false after oth.unhook | Remove the entry of the target when its last hook is gone. An empty list of hooks must not count as hooked |
| tells two functions apart | Strict | false for a second C function while the first has a hook | Use the Closure pointer as the key. Two newcclosure functions can have the same native entry function |
<!-- checks:end -->

## See also

- [`oth.hook`](oth.hook.md): hooks a C function so that the hook runs on its own thread and not on the thread of the caller
- [`oth.unhook`](oth.unhook.md): removes a hook that oth.hook made
- [`isfunctionhooked`](../Closures/isfunctionhooked.md): tells whether a function has a hook at this moment
