# ArgumentFilter.new

Makes a call filter that matches when one argument is equal to a value. Use it to hook a function only for one key, one object or one string.

**Optional** | Closures

## Syntax

```luau
ArgumentFilter.new(Index: number, Value: any): ArgumentFilter
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Index` | `number` | Which argument to look at. The first argument is 1. In a `__namecall` hook the object is argument 1. |
| `Value` | `any` | The value to look for. It can be `nil`. |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Filter` | `ArgumentFilter` | A filter object for `hookfunction`, `hookmetamethod`, `oth.hook` or `getfilter` |

## Behavior

- The comparison is raw. Tables, functions and Instances match only the same object, and `__eq` does not run.
- Types count: `5` is not `"5"`, and `nil` is not `false`.
- With `StripNull`, a string is compared only up to its first zero byte. A game can add a zero byte and more characters to a string to get around a filter.

Athena says that a missing argument is the same as `nil`. Lynx says that it never matches. finalUNC does not check this case.

The filter object has these properties:

| Property | Type | Description |
| --- | --- | --- |
| `ArgumentIndex` | `number` | The index |
| `Argument` | `any` | The value |
| `StripNull` | `boolean` | `false` at the start |

## Errors

| When | What happens |
| --- | --- |
| `Index` is below 1 or not a whole number | An error |

## Example

```luau
local Damage = newcclosure(function(Part, Amount)
    return `{Part} loses {Amount}`
end)

local Original
Original = hookfunction(Damage, function(Part, Amount)
    return Original(Part, Amount * 2)
end, ArgumentFilter.new(1, "Head"))

print(Damage("Head", 10)) --> Head loses 20
print(Damage("Arm", 10)) --> Arm loses 10
```

## Notes for executor developers

Keep the value with `lua_ref`, so the garbage collector cannot free it. For the check, read the slot `L->base + Index - 1` and compare it with `luaO_rawequalObj`.

- Compare the index with `lua_gettop(L)` first. A slot above the top holds an old value of another call.
- For `StripNull`, use the length of the `TString` and `memchr`. `strcmp` stops at the first zero byte also when `StripNull` is `false`.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| matches the value | Core | a call with "a" goes to the hook, and a call with "b" goes to the original | Compare the argument with the stored value by luaO_rawequalObj. Keep the value alive with lua_ref while the filter lives |
| reads the argument at the index | Core | with index 2, only the second argument counts | Index 1 is the first argument, which is L->base in your C function. Read L->base + Index - 1 |
| ignores __eq | Strict | the same table matches. A table that is only equal through __eq does not | Do not use lua_equal, because it calls __eq. lua_rawequal compares tables by their address |
| keeps types apart | Strict | 5 is not "5", and nil is not false | Compare the type tags first. Do not convert the argument to a string and do not test it with lua_toboolean |
| StripNull ignores what follows a zero byte | Strict | "Kick\0x" matches "Kick" only after StripNull = true | The default is false: compare the full length of the TString. With StripNull, compare only the bytes before the first zero byte |
| shows its settings | Strict | ArgumentIndex, Argument and StripNull give the values of the filter | Answer these names in __index of the filter object |
| refuses the index 0 | Strict | an index below 1 raises an error | Check that the index is a whole number above 0 when you make the filter. Index 0 would read the function slot |
<!-- checks:end -->

## See also

- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`TypeFilter.new`](TypeFilter.new.md): makes a call filter that matches when one argument has a given type
- [`ArgCountFilter.new`](ArgCountFilter.new.md): makes a call filter that matches when a call has an exact number of arguments
- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
