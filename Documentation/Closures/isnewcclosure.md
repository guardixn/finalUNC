# isnewcclosure

Tells whether `newcclosure` made the function. It separates the wrappers of your scripts from real native functions, which `iscclosure` cannot do.

**Extended** | Closures | Also named `iscustomcclosure`, `is_new_c_closure`

## Syntax

```luau
isnewcclosure(Target: (...any) -> ...any): boolean
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to check |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsWrapper` | `boolean` | `true` if `Target` is a wrapper from `newcclosure`, otherwise `false` |

## Behavior

- `false` for native functions, for Luau functions, and for the Luau function inside a wrapper.
- `false` for the result of `coroutine.wrap`. It is a C function that a script made, but `newcclosure` did not make it.
- After `hookfunction` and `restorefunction`, a wrapper gives `true` and a native function gives `false`.

Executors differ for a copy of a wrapper, for functions that are hooked at the moment, and for functions of the executor itself.

## Errors

| When | What happens |
| --- | --- |
| `Target` is not a function | An error on most executors. `false` is also accepted, `true` is wrong. |

## Example

```luau
local function Greet()
    return "hello"
end

local Wrapper = newcclosure(Greet)

print(isnewcclosure(Wrapper)) --> true
print(isnewcclosure(Greet)) --> false
print(isnewcclosure(math.abs)) --> false
```

## Notes for executor developers

Look for the `Closure` pointer in the wrapper map of `newcclosure`.

- If you compare `c.f` with the generic handler and `hookfunction` uses the same handler for C targets, hooked native functions look like wrappers. Use the map entry and mark it as a wrapper.
- Do not combine `iscclosure` and `isexecutorclosure`.
- Remove the map entry when the collector frees the wrapper. If it stays, a new C closure at the same address counts as a wrapper.

finalUNC first proves that `newcclosure` makes a C function, and skips the checks if it does not.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| true for newcclosure functions | Core | true for a function that newcclosure returned | Register each wrapper in newcclosure, or compare c.f with your generic newcclosure handler |
| false for native functions | Core | false for math.abs and for the engine method game.GetService | A C closure alone is not enough. Look for the wrapper entry and return false when there is none |
| false for Luau functions | Core | false for a Luau function, also after newcclosure wrapped it | Register the wrapper and not the function that it wraps |
| false for coroutine.wrap functions | Strict | false for a C closure that the script made without newcclosure | Do not combine iscclosure and isexecutorclosure. A function from coroutine.wrap can pass both. Check for your own handler |
| right again after a hook and a restore | Strict | true for a wrapper and false for a C function, after hookfunction and restorefunction | hookfunction often uses the same handler as newcclosure. Put the old c.f and the old wrapper entry back in restorefunction |
| new functions do not count as wrappers | Strict | after 500 wrappers are gone and their memory is free, none of 3000 new functions counts as a wrapper | The allocator uses the address of a dead closure again. Remove the wrapper entry when the collector frees the closure |
| never true for other values | Strict | false or an error for nil, a number, a string and a table | Check the type with luaL_checktype(L, 1, LUA_TFUNCTION) before you look for an entry. Most executors raise the error. A plain false is also correct |
<!-- checks:end -->

## See also

- [`newcclosure`](newcclosure.md): wraps a Luau function in a C closure that behaves the same
- [`iscclosure`](iscclosure.md): tells whether a function is native code
- [`isexecutorclosure`](isexecutorclosure.md): tells whether the executor or one of its scripts made the function
