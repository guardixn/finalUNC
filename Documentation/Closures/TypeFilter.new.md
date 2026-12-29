# TypeFilter.new

Makes a call filter that matches when one argument has a given type. Use it when a function accepts several types and your hook needs only one of them.

**Optional** | Closures

## Syntax

```luau
TypeFilter.new(Index: number, Type: string): TypeFilter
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

## Notes for executor developers

Read the type tag of the slot and compare its name with the stored name. Intern the name when you make the filter, so the check compares two pointers.

- `lua_isstring` and `lua_isnumber` convert values. Use `lua_type`.
- `lua_typename(L, lua_type(L, Index))` gives the name of `type`. `luaL_typename(L, Index)` gives the name of `typeof`, which reads the `__type` field of a userdata. Say in your docs which of the two you use.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| matches the type | Core | with "string", a string goes to the hook, and a number goes to the original | Compare the type name of the argument with the stored name. Read the type of the value and do not convert it: lua_isstring is also true for numbers |
| reads the argument at the index | Core | with index 2, only the second argument counts | Index 1 is the first argument, which is L->base in your C function. Read L->base + Index - 1 |
| knows the basic types | Strict | boolean, function, number, string, table and nil each match only their own type | Take the name from the VM: lua_typename(L, lua_type(L, Index)) is type, and luaL_typename(L, Index) is typeof. Then you need no list of your own |
| does not match a missing argument | Strict | a call without arguments goes to the original when the type is "string" | Compare the index with lua_gettop before you read the slot. A slot above the top holds a value of an earlier call |
| shows its settings | Strict | ArgumentIndex and ArgumentType give the values of the filter | Answer these names in __index of the filter object |
| refuses bad settings | Strict | the index 0 and a table as the type raise an error | Check both arguments when you make the filter, not when a call arrives |
<!-- checks:end -->

## See also

- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`InstanceTypeFilter.new`](InstanceTypeFilter.new.md): makes a call filter that matches when one argument is an Instance of a given class
- [`UserdataTypeFilter.new`](UserdataTypeFilter.new.md): makes a call filter that matches when one argument is a userdata of the same kind as an example
- [`ArgumentFilter.new`](ArgumentFilter.new.md): makes a call filter that matches when one argument is equal to a value
