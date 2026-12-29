# newlclosure

Wraps any function in a new Luau closure that calls it. Scripts use it to get a hook with few upvalues, or a Luau function where only a native one exists.

**Extended** | Closures | Also named `new_l_closure`, `newlc`

## Syntax

```luau
newlclosure<A..., R...>(Target: (A...) -> R..., Name: string?): (A...) -> R...
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `(...any) -> ...any` | The function to wrap. It can be a C function, a Luau function or the result of `newcclosure`. |
| `Name` | `string?` | The name that `debug.info` shows for the wrapper. Lynx uses it as the source and not as the name. Athena does not have this parameter. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Wrapper` | `(...any) -> ...any` | A new Luau function that calls `Target`, also when `Target` is a Luau function |

## Behavior

- `islclosure` gives `true` for the wrapper, and `iscclosure` gives `false`.
- All arguments and results go through with their count.
- The wrapper shows no upvalue of `Target`. On most executors it has none at all. On Athena its only upvalue is `Target` itself.
- Use it to give `hookfunction` a hook that captures many variables.
- Yields and errors go through without a change.

Executors differ on the default name of the wrapper, and on whether a later hook on `Target` reaches the wrapper.

## Errors

| When | What happens |
| --- | --- |
| `Target` is missing or is not a function | An error |

## Example

```luau
local Absolute = newlclosure(math.abs)

print(Absolute(-5)) --> 5
print(islclosure(math.abs)) --> false
print(islclosure(Absolute)) --> true
```

## Notes for executor developers

Build a proto with `is_vararg = 1`, `nups = 0` and `Target` in its constant table. The code is `PREPVARARGS`, `LOADK`, `GETVARARGS`, `CALL` and `RETURN`, with open counts for the arguments and the results. The collector marks functions in the constant table of a proto, so `Target` lives as long as the wrapper. Use `luaC_objbarrier` when you write the constant.

> [!WARNING]
> Common mistakes:
>
> - The wrapper is a clone of `Target`, so `debug.getupvalues` still shows all captured values.
> - All wrappers share one proto and `Name` goes into its `debugname`, so each new wrapper renames the older ones.
> - The function returns `Target` when `Target` is already a Luau function.
> - The function copies a C closure and sets `isC` to 0. The VM then reads the C fields of the union as a `Proto` and crashes.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| turns a C function into a Luau function | Core | the wrapper of math.abs is a Luau function and gives the results of math.abs | Build a real proto and a Luau closure for it. If you set isC to 0 on a copy of a C closure, the VM reads the C fields of the union as a Proto and crashes |
| makes a new function | Core | the wrapper of a Luau function is not the function itself | Make a wrapper for Luau functions too. Scripts use it to get a function without upvalues, so do not return the input |
| passes all values | Core | each argument and each result goes through for a Luau function, a C function and a newcclosure function, with nil at the end and with no values | The stub must be vararg: PREPVARARGS, LOADK, GETVARARGS, CALL and RETURN with open counts. A fixed number of parameters or results loses values |
| hides the upvalues of its target | Strict | debug.getupvalues gives an empty table, or a table with only the wrapped function | Put the target in the constant table of the stub proto and set nups to 0. A stub that captures the target is also correct. A clone of the target is not, because it shows all captured values |
| removes the upvalue limit of hookfunction | Strict | a Luau function accepts the wrapper of a hook that has five upvalues | Let the wrapper hold at most the target itself, so hookfunction does not count the upvalues of the function inside |
| a yield goes through | Strict | a yield in the wrapped function stops the coroutine of the caller, and the resume gives the results | Call the target with a normal CALL instruction. It adds no C boundary, so yields work without more code |
| error values stay the same | Strict | a table that the wrapped function raises arrives as the same table | Do not catch the error in the wrapper. A pcall and a new error change tables or add a position |
| the wrapped function stays alive | Strict | after a garbage collection, 200 wrappers still return the values of their own functions | The collector marks functions in the constant table of a proto. Store the target there with a write barrier (luaC_objbarrier), and not as a raw pointer in the code |
| uses the given name | Strict | debug.info shows the second argument as the name or the source of the wrapper. An executor without this argument skips the check | Write the name to debugname of the stub proto as an interned string, with a write barrier. Give each wrapper its own proto, or all wrappers share the last name |
| rejects values that are not functions | Strict | a number, a string, a table and nil raise an error | Check the argument with luaL_checktype(L, 1, LUA_TFUNCTION) when newlclosure runs, not at the first call of the wrapper |
<!-- checks:end -->

## See also

- [`newcclosure`](newcclosure.md): wraps a Luau function in a C closure that behaves the same
- [`islclosure`](islclosure.md): tells whether a function is Luau code
- [`wrapclosure`](wrapclosure.md): wraps a function in a new function of the same type, C for C and Luau for Luau
- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
