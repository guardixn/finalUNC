# ArgCountFilter.new

Makes a call filter that matches when a call has an exact number of arguments. Use it to tell two forms of one function apart.

**Extended** | Closures

## Syntax

```luau
ArgCountFilter.new(Count: number): ArgCountFilter
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Count` | `number` | The number of arguments, 0 or more |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Filter` | `ArgCountFilter` | A filter object for `hookfunction`, `hookmetamethod`, `oth.hook` or `getfilter` |

## Behavior

- `nil` counts as an argument, also at the end. `f(1, nil)` has two arguments.
- In a method call, the object counts too. `Object:Method(5)` has two arguments.

The filter object has these properties:

| Property | Type | Description |
| --- | --- | --- |
| `ArgumentCount` | `number` | The number of arguments |

## Errors

| When | What happens |
| --- | --- |
| `Count` is negative or not a whole number | An error |

## Example

```luau
local Call = getfilter(ArgCountFilter.new(2), function(...)
    return `{select("#", ...)} arguments`
end, function()
    return "exactly two arguments"
end)

print(Call(1, 2)) --> exactly two arguments
print(Call(1, nil)) --> exactly two arguments
print(Call(1)) --> 1 arguments
```

## Notes for executor developers

Compare `lua_gettop(L)` with the count at the start of your C function. After the first push the number is wrong.

Do not remove `nil` values at the end of the argument list. `lua_gettop` counts them, and `select("#", ...)` shows them to the script.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| matches the exact number | Core | with 2, a call with two arguments goes to the hook, and calls with one or three go to the original | Compare lua_gettop(L) with the count when your C function starts, before you push anything |
| counts nil | Strict | (1, nil) has two arguments | Do not stop at the first nil and do not remove nil at the end. lua_gettop counts each slot |
| accepts zero | Strict | with 0, only a call without arguments goes to the hook | Allow 0 as the count. It is a normal way to find calls without arguments |
| counts the object of a method call | Strict | Object:Method(5) has two arguments, because the object is argument 1 | The instruction NAMECALL puts the object in the first argument slot. Do not subtract it |
| shows its setting | Strict | ArgumentCount gives the number of the filter | Answer this name in __index of the filter object |
| refuses a negative number | Strict | -1 raises an error | Check that the count is a whole number of 0 or more when you make the filter |
<!-- checks:end -->

## See also

- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`ArgumentFilter.new`](ArgumentFilter.new.md): makes a call filter that matches when one argument is equal to a value
- [`NotFilter.new`](NotFilter.new.md): makes a call filter that matches when another filter does not match
