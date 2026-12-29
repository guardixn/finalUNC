# isunhookable

Tells whether `makeunhookable` protects a function. Ask it before `hookfunction`, so your script can show a clear message.

**Extended** | Closures

## Syntax

```luau
isunhookable(Target: (...any) -> ...any): boolean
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

## Errors

The docs of Wave do not define errors.

## Example

```luau
local function Secret()
    return 5
end

print(isunhookable(Secret)) --> false
makeunhookable(Secret)
print(isunhookable(Secret)) --> true
```

## Notes for executor developers

Read the set that `makeunhookable` writes, with the `Closure` pointer as the key, and push a boolean. A missing entry means `false` and not `nil`.

finalUNC asks only after it saw that `hookfunction` works and that the protected function kept its old behavior.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| false for a normal function | Core | false for a Luau function that nobody protected | Look the Closure up in the set that makeunhookable writes, and push a boolean. Do not return nil when there is no entry |
| true after makeunhookable | Core | true for a Luau function and for a C function after makeunhookable | Use one set for both functions and the Closure pointer as the key. A key from the proto does not exist for a C function |
| other functions stay hookable | Strict | false for a second function from the same source line | Do not use the proto as the key, because all functions of one source line share it |
<!-- checks:end -->

## See also

- [`makeunhookable`](makeunhookable.md): protects a function, so that hookfunction cannot replace it
- [`isfunctionhooked`](isfunctionhooked.md): tells whether a function has a hook at this moment
- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
