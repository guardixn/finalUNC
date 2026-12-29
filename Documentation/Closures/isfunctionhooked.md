# isfunctionhooked

Tells whether a function has a hook at this moment. Call it before `restorefunction`, which raises an error for a function without a hook.

**Extended** | Closures

## Syntax

```luau
isfunctionhooked(Target: (...any) -> ...any): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to ask about |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsHooked` | `boolean` | `true` if `hookfunction` changed the function and nobody restored it, otherwise `false` |

## Behavior

- It works for Luau functions, C functions and `newcclosure` functions.
- It stays `true` when the function gets a second hook.
- It is `false` after `restorefunction`, also when the function had more than one hook.
- Only the target counts. The hook function and other functions from the same source line give `false`.
- A `hookfunction` call that raised an error does not change the result.

Executors differ in these situations, so do not depend on them: the result after `hookfunction(Target, Original)`, the result for the original that `hookfunction` returned, and hooks from other functions such as `oth.hook` or `hookproto`.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function | An error on most executors. `false` is also accepted, `true` is wrong. |

## Example

```luau
local function Greet()
    return "hello"
end

print(isfunctionhooked(Greet)) --> false

hookfunction(Greet, function()
    return "hooked"
end)
print(isfunctionhooked(Greet)) --> true

restorefunction(Greet)
print(isfunctionhooked(Greet)) --> false
```

## Notes for executor developers

Look up the `Closure` pointer in the map that `hookfunction` fills, and push the result with `lua_pushboolean`.

- Do not use the proto or `c.f` as the key. All closures from one source line share a proto, and all results of `coroutine.wrap` share a C function.
- Remove the entry when the collector frees the closure, or hold a reference to the target while it is hooked. The allocator uses the address of a dead closure again, and a new function at that address then counts as hooked.
- In `hookfunction`, check the arguments first and write to the map last.
- Do not return `nil` for an unknown function.

All checks need a `hookfunction` that really changes functions. finalUNC proves this first and skips the checks if the proof fails, because an answer about a hook that does not exist has no value.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| false for a function without a hook | Core | false for a Luau function, a C function and a newcclosure function that never had a hook | Look up the Closure pointer in the hook map and push a boolean. Do not return nil when there is no entry |
| knows a hook that the VM runs | Core | true for string.reverse while Text:reverse() gives the result of a hook, and false when restorefunction has removed the hook | Read the same record that hookfunction and restorefunction change. A second list goes out of step with the real state of the Closure |
| true after a hook | Core | true for each type of function after hookfunction | Write to the same map in every path of hookfunction. The paths for Luau, C and newcclosure targets are often separate, and one of them does not register the hook |
| false after a restore | Core | false again after restorefunction, also when the function had two hooks | Delete the complete entry of the target in restorefunction, not only the last hook of the chain |
| true with two hooks | Strict | true after a second hook on the same function | Set the state on a hook, do not toggle it. If the second hook replaces the entry, keep it marked as hooked |
| only the target counts as hooked | Strict | false for the hook function and for a second function from the same source line | Use the Closure pointer as the key. A key from the proto or from the C function pointer marks all similar functions |
| false after a hook that failed | Strict | false when hookfunction raised an error because of a bad hook argument | In hookfunction, check all arguments first and write to the hook map last |
| new functions do not inherit a hook | Strict | after 200 hooked functions are gone and their memory is free, none of 2000 new functions counts as hooked | The allocator uses the address of a dead closure again. Remove the map entry when the collector frees the closure, or hold a reference to the target while it is hooked |
| never true for other values | Strict | false or an error for nil, a number, a string and a table | Check the type with luaL_checktype(L, 1, LUA_TFUNCTION) before you look for an entry. Most executors raise the error. A plain false is also correct |
<!-- checks:end -->

## See also

- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
- [`restorefunction`](restorefunction.md): removes every hook from a function, so it runs its first original code again
- [`oth.is_hooked`](../Threads/oth.is_hooked.md): tells whether a function has a hook from oth.hook
