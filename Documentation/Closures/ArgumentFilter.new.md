# ArgumentFilter.new

Makes a call filter that matches when one argument is equal to a value. Use it to hook a function only for one key, one object or one string.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
ArgumentFilter.new(Index: number, Value: any): ArgumentFilter
```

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

## How to build it

Keep the value with `lua_ref`, so the garbage collector cannot free it. For the check, read the slot `L->base + Index - 1` and compare it with `luaO_rawequalObj`.

- Compare the index with `lua_gettop(L)` first. A slot above the top holds an old value of another call.
- For `StripNull`, use the length of the `TString` and `memchr`. `strcmp` stops at the first zero byte also when `StripNull` is `false`.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"ArgumentFilter.new"}}
```

**Core checks (2)**

<details>
<summary>matches the value</summary>

**Expected:** a call with "a" goes to the hook, and a call with "b" goes to the original

**How to fix:** Compare the argument with the stored value by luaO\_rawequalObj. Keep the value alive with lua\_ref while the filter lives

</details>
<details>
<summary>reads the argument at the index</summary>

**Expected:** with index 2, only the second argument counts

**How to fix:** Index 1 is the first argument, which is L-\>base in your C function. Read L-\>base + Index - 1

</details>

**Edge cases (5)**

<details>
<summary>ignores __eq</summary>

**Expected:** the same table matches. A table that is only equal through \_\_eq does not

**How to fix:** Do not use lua\_equal, because it calls \_\_eq. lua\_rawequal compares tables by their address

</details>
<details>
<summary>keeps types apart</summary>

**Expected:** 5 is not "5", and nil is not false

**How to fix:** Compare the type tags first. Do not convert the argument to a string and do not test it with lua\_toboolean

</details>
<details>
<summary>StripNull ignores what follows a zero byte</summary>

**Expected:** "Kick\0x" matches "Kick" only after StripNull = true

**How to fix:** The default is false: compare the full length of the TString. With StripNull, compare only the bytes before the first zero byte

</details>
<details>
<summary>shows its settings</summary>

**Expected:** ArgumentIndex, Argument and StripNull give the values of the filter

**How to fix:** Answer these names in \_\_index of the filter object

</details>
<details>
<summary>refuses the index 0</summary>

**Expected:** an index below 1 raises an error

**How to fix:** Check that the index is a whole number above 0 when you make the filter. Index 0 would read the function slot

</details>
<!-- checks:end -->

## See also

- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`TypeFilter.new`](TypeFilter.new.md): makes a call filter that matches when one argument has a given type
- [`ArgCountFilter.new`](ArgCountFilter.new.md): makes a call filter that matches when a call has an exact number of arguments
- [`hookfunction`](hookfunction.md): replaces the behavior of a function for every caller, and returns a function that still runs the old behavior
