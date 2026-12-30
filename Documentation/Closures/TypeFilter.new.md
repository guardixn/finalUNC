# TypeFilter.new

Makes a call filter that matches when one argument has a given type. Use it when a function accepts several types and your hook needs only one of them.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
TypeFilter.new(Index: number, Type: string): TypeFilter
```

## Example

```luau
local Describe = getfilter(TypeFilter.new(1, "number"), function(Value)
    return `other: {tostring(Value)}`
end, function(Value)
    return `number: {Value}`
end)

print(Describe(42)) --> number: 42
print(Describe("42")) --> other: 42
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Index` | `number` | Which argument to look at. The first argument is 1. In a `__namecall` hook the object is argument 1. |
| `Type` | `string` | The name of the type, such as `"string"` or `"table"` |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Filter` | `TypeFilter` | A filter object for `hookfunction`, `hookmetamethod`, `oth.hook` or `getfilter` |

## Behavior

- The names `nil`, `boolean`, `number`, `string`, `table`, `function` and `thread` work on every executor.
- A number is not a string, also when Luau could convert it.

The executors use different names for Roblox types:

| Executor | Compares with | Name of an Instance |
| --- | --- | --- |
| Athena | `typeof` | `"Instance"` |
| Lynx | `type` | `"userdata"` |

Use [`InstanceTypeFilter`](InstanceTypeFilter.new.md) or [`UserdataTypeFilter`](UserdataTypeFilter.new.md) for these values, because they work the same on both.

The filter object has these properties:

| Property | Type | Description |
| --- | --- | --- |
| `ArgumentIndex` | `number` | The index |
| `ArgumentType` | `string` | The name of the type |

## Errors

| When | What happens |
| --- | --- |
| `Index` is below 1 or not a whole number | An error |
| `Type` is not a string | An error |

## How to build it

Read the type tag of the slot and compare its name with the stored name. Intern the name when you make the filter, so the check compares two pointers.

- `lua_isstring` and `lua_isnumber` convert values. Use `lua_type`.
- `lua_typename(L, lua_type(L, Index))` gives the name of `type`. `luaL_typename(L, Index)` gives the name of `typeof`, which reads the `__type` field of a userdata. Say in your docs which of the two you use.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"TypeFilter.new"}}
```

**Core checks (2)**

<details>
<summary>matches the type</summary>

**Expected:** with "string", a string goes to the hook, and a number goes to the original

**How to fix:** Compare the type name of the argument with the stored name. Read the type of the value and do not convert it: lua\_isstring is also true for numbers

</details>
<details>
<summary>reads the argument at the index</summary>

**Expected:** with index 2, only the second argument counts

**How to fix:** Index 1 is the first argument, which is L-\>base in your C function. Read L-\>base + Index - 1

</details>

**Edge cases (4)**

<details>
<summary>knows the basic types</summary>

**Expected:** boolean, function, number, string, table and nil each match only their own type

**How to fix:** Take the name from the VM: lua\_typename(L, lua\_type(L, Index)) is type, and luaL\_typename(L, Index) is typeof. Then you need no list of your own

</details>
<details>
<summary>does not match a missing argument</summary>

**Expected:** a call without arguments goes to the original when the type is "string"

**How to fix:** Compare the index with lua\_gettop before you read the slot. A slot above the top holds a value of an earlier call

</details>
<details>
<summary>shows its settings</summary>

**Expected:** ArgumentIndex and ArgumentType give the values of the filter

**How to fix:** Answer these names in \_\_index of the filter object

</details>
<details>
<summary>refuses bad settings</summary>

**Expected:** the index 0 and a table as the type raise an error

**How to fix:** Check both arguments when you make the filter, not when a call arrives

</details>
<!-- checks:end -->

## See also

- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`InstanceTypeFilter.new`](InstanceTypeFilter.new.md): makes a call filter that matches when one argument is an Instance of a given class
- [`UserdataTypeFilter.new`](UserdataTypeFilter.new.md): makes a call filter that matches when one argument is a userdata of the same kind as an example
- [`ArgumentFilter.new`](ArgumentFilter.new.md): makes a call filter that matches when one argument is equal to a value
