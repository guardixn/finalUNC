# ArgCountFilter.new

Makes a call filter that matches when a call has an exact number of arguments. Use it to tell two forms of one function apart.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
ArgCountFilter.new(Count: number): ArgCountFilter
```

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

## How to build it

Compare `lua_gettop(L)` with the count at the start of your C function. After the first push the number is wrong.

Do not remove `nil` values at the end of the argument list. `lua_gettop` counts them, and `select("#", ...)` shows them to the script.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"ArgCountFilter.new"}}
```

**Core checks (1)**

<details>
<summary>matches the exact number</summary>

**Expected:** with 2, a call with two arguments goes to the hook, and calls with one or three go to the original

**How to fix:** Compare lua\_gettop(L) with the count when your C function starts, before you push anything

</details>

**Edge cases (5)**

<details>
<summary>counts nil</summary>

**Expected:** (1, nil) has two arguments

**How to fix:** Do not stop at the first nil and do not remove nil at the end. lua\_gettop counts each slot

</details>
<details>
<summary>accepts zero</summary>

**Expected:** with 0, only a call without arguments goes to the hook

**How to fix:** Allow 0 as the count. It is a normal way to find calls without arguments

</details>
<details>
<summary>counts the object of a method call</summary>

**Expected:** Object:Method(5) has two arguments, because the object is argument 1

**How to fix:** The instruction NAMECALL puts the object in the first argument slot. Do not subtract it

</details>
<details>
<summary>shows its setting</summary>

**Expected:** ArgumentCount gives the number of the filter

**How to fix:** Answer this name in \_\_index of the filter object

</details>
<details>
<summary>refuses a negative number</summary>

**Expected:** -1 raises an error

**How to fix:** Check that the count is a whole number of 0 or more when you make the filter

</details>
<!-- checks:end -->

## See also

- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`ArgumentFilter.new`](ArgumentFilter.new.md): makes a call filter that matches when one argument is equal to a value
- [`NotFilter.new`](NotFilter.new.md): makes a call filter that matches when another filter does not match
