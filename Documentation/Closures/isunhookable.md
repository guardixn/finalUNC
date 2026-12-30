# isunhookable

Tells whether `makeunhookable` protects a function. Ask it before `hookfunction`, so your script can show a clear message.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
isunhookable(Target: (...any) -> ...any): boolean
```

## Example

```luau
local function Secret()
    return 5
end

print(isunhookable(Secret)) --> false
makeunhookable(Secret)
print(isunhookable(Secret)) --> true
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to check |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsProtected` | `boolean` | `true` if hooks are blocked for this function, otherwise `false` |

## Behavior

- `false` for a function that nobody protected.
- `true` after `makeunhookable`, for Luau functions and for C functions.
- Other functions from the same source line stay `false`.

Wave documents this function.

## How to build it

Read the set that `makeunhookable` writes, with the `Closure` pointer as the key, and push a boolean. A missing entry means `false` and not `nil`.

finalUNC asks only after it saw that `hookfunction` works and that the protected function kept its old behavior.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"isunhookable"}}
```

**Core checks (2)**

<details>
<summary>false for a normal function</summary>

**Expected:** false for a Luau function that nobody protected

**How to fix:** Look the Closure up in the set that makeunhookable writes, and push a boolean. Do not return nil when there is no entry

</details>
<details>
<summary>true after makeunhookable</summary>

**Expected:** true for a Luau function and for a C function after makeunhookable

**How to fix:** Use one set for both functions and the Closure pointer as the key. A key from the proto does not exist for a C function

</details>

**Edge cases (1)**

<details>
<summary>other functions stay hookable</summary>

**Expected:** false for a second function from the same source line

**How to fix:** Do not use the proto as the key, because all functions of one source line share it

</details>
<!-- checks:end -->

## See also

- [`makeunhookable`](makeunhookable.md): protects a function, so that hookfunction cannot replace it
- [`isfunctionhooked`](isfunctionhooked.md): tells whether a function has a hook at this moment
- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
