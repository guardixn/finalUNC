# UserdataTypeFilter.new

Makes a call filter that matches when one argument is a userdata of the same kind as an example. Use it for Roblox types such as `CFrame`, `UDim2` or `Color3`.

**Optional** | Closures

## Syntax

```luau
UserdataTypeFilter.new(Index: number, Example: userdata): UserdataTypeFilter
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Index` | `number` | Which argument to look at. The first argument is 1. In a `__namecall` hook the object is argument 1. |
| `Example` | `userdata` | Any value of the kind that you want to match |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Filter` | `UserdataTypeFilter` | A filter object for `hookfunction`, `hookmetamethod`, `oth.hook` or `getfilter` |

## Behavior

- Only the kind of the example counts. `CFrame.new()` matches every `CFrame`.
- All Instances are one kind. Use [`InstanceTypeFilter`](InstanceTypeFilter.new.md) for a class.
- Values that are not a userdata never match.

> [!NOTE]
> A `Vector3` is a native value of Luau and not a userdata. Use `TypeFilter` for it: `"Vector3"` on Athena, `"vector"` on Lynx.

The filter object has these properties:

| Property | Type | Description |
| --- | --- | --- |
| `ArgumentIndex` | `number` | The index |
| `UserdataType` | `userdata` | Write-only. A new example changes the kind. |

## Errors

| When | What happens |
| --- | --- |
| `Index` is below 1 or not a whole number | An error |
| `Example` is not a userdata | An error |

## Example

```luau
local Read = getfilter(UserdataTypeFilter.new(1, CFrame.new()), function()
    return "something else"
end, function(Frame)
    return `a CFrame at {Frame.X}`
end)

print(Read(CFrame.new(5, 0, 0))) --> a CFrame at 5
print(Read(UDim2.new())) --> something else
```

## Notes for executor developers

Store the userdata tag (`lua_userdatatag`) and the metatable pointer of the example, and compare both with the argument. You do not need to keep the example itself.

- Do not compare the tag alone. Each userdata from `lua_newuserdata` has the tag 0, also when the types are different.
- Do not compare the results of `typeof`. The name comes from the `__type` field of the metatable, and a script can change that field.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| matches the kind of the example | Core | with a CFrame as the example, another CFrame goes to the hook, and a UDim2 goes to the original | Keep the userdata tag and the metatable of the example, and compare both with the argument. Do not compare the values |
| never matches other types | Strict | nil, a number, a string and a table go to the original without an error | Check for LUA_TUSERDATA first. A table has a metatable too, but no userdata tag |
| all Instances are one kind | Strict | with a Folder as the example, a Part goes to the hook, and a CFrame goes to the original | All Instances share one userdata tag and one metatable. Do not add the class to the comparison, because InstanceTypeFilter does that |
| shows its index | Strict | ArgumentIndex gives the index of the filter | Answer this name in __index of the filter object. UserdataType is write-only, because the filter keeps only the kind |
| refuses an example that is not a userdata | Strict | a number and a table as the example raise an error | Check the example with luaL_checktype(L, 2, LUA_TUSERDATA). A Vector3 is not a userdata in Luau, so it is refused too |
<!-- checks:end -->

## See also

- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`TypeFilter.new`](TypeFilter.new.md): makes a call filter that matches when one argument has a given type
- [`InstanceTypeFilter.new`](InstanceTypeFilter.new.md): makes a call filter that matches when one argument is an Instance of a given class
