# oth.unhook

Removes a hook that `oth.hook` made. `restorefunction` does not know these hooks on every executor, so use this function for them.

**Extended** | [Threads](../README.md#threads)

## Syntax

```luau
oth.unhook(Target: (...any) -> ...any, HookOrOriginal: ((...any) -> ...any)?): boolean
```

## Example

```luau
local Target = newcclosure(function()
    return "original"
end)

local Original = oth.hook(Target, function()
    return "hooked"
end)

print(Target()) --> hooked

oth.unhook(Target, Original)
print(Target()) --> original
print(Original()) --> original
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function that is hooked |
| `HookOrOriginal` | `((...any) -> ...any)?` | The hook, or the function that `oth.hook` returned. Synapse V3 needs it. Volt and Saiko ignore it. Always give it, so that the script works in each executor. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Success` | `boolean` | `true` if a hook was removed. Athena, Potassium and Volcano do not document a result, so nothing is also accepted. |

## Behavior

- When the last hook is gone, the target runs its own code again.
- The function that `oth.hook` returned still works after the hook is removed.
- The target can be hooked again.
- Without a hook, the result is `false` in Volt, Saiko and Madium, and the function does not change.

Executors differ if there are two hooks and no second argument. Saiko removes all hooks. Madium removes nothing and returns `false`.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function | An error on Madium. Other executors do not document errors. |

## How to build it

Find the target in your hook list. Remove the entry for the hook. If it was the last one, write the saved `c.f` and `c.cont` back into the closure.

- **Do not free the copy of the original.** A script can hold it. It is a normal closure, so the garbage collector frees it later.
- **Remove the whole entry with the last hook.** If you keep it, the next `oth.hook` call can save the wrong original.
- **Running calls.** Another thread can still be in the target. Do not free its hook data until that call is done.
- **Return the truth.** `false` tells the script that the target had no hook.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"oth.unhook"}}
```

**Core checks (2)**

<details>
<summary>the VM runs the original again</summary>

**Expected:** Text:reverse() gives the reversed text again after a hook on string.reverse and oth.unhook

**How to fix:** Write the saved c.f and c.cont back into the Closure object. For Text:reverse(), the VM reads the function from the metatable of strings, so a new function in a table does not reach this call

</details>
<details>
<summary>restores the function</summary>

**Expected:** after oth.unhook, the target gives its own results again

**How to fix:** Write the saved c.f and c.cont back into the closure of the target when its last hook is removed

</details>

**Edge cases (4)**

<details>
<summary>reports success</summary>

**Expected:** the result is true, or nothing in executors that do not document a result

**How to fix:** Return true when you removed a hook. false means that nothing changed

</details>
<details>
<summary>does not report success without a hook</summary>

**Expected:** a function that was never hooked gives false, nil or an error, and still works

**How to fix:** Look the target up in your hook list. If it is not there, return false and do not write to the closure

</details>
<details>
<summary>keeps the returned original usable</summary>

**Expected:** the function that oth.hook returned still runs the original after oth.unhook

**How to fix:** Do not clear or free the copy of the original when you remove the hook. A script can still hold it

</details>
<details>
<summary>allows a new hook</summary>

**Expected:** the target can be hooked again after oth.unhook, and only the new hook runs

**How to fix:** Remove the whole entry of the target from your hook list. An old entry makes the next oth.hook save the wrong original

</details>
<!-- checks:end -->

## See also

- [`oth.hook`](oth.hook.md): hooks a C function so that the hook runs on its own thread and not on the thread of the caller
- [`oth.is_hooked`](oth.is_hooked.md): tells whether a function has a hook from oth.hook
- [`restorefunction`](../Closures/restorefunction.md): removes every hook from a function, so it runs its first original code again
