# UserdataTypeFilter.new

Makes a call filter that matches when one argument is a userdata of the same kind as an example. Use it for Roblox types such as `CFrame`, `UDim2` or `Color3`.

**Optional** | [Closures](../README.md#closures)

## Syntax

```luau
UserdataTypeFilter.new(Index: number, Example: userdata): UserdataTypeFilter
```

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

## How to build it

Store the userdata tag (`lua_userdatatag`) and the metatable pointer of the example, and compare both with the argument. You do not need to keep the example itself.

- Do not compare the tag alone. Each userdata from `lua_newuserdata` has the tag 0, also when the types are different.
- Do not compare the results of `typeof`. The name comes from the `__type` field of the metatable, and a script can change that field.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"UserdataTypeFilter.new"}}
```

**Core checks (1)**

<details>
<summary>matches the kind of the example</summary>

**Expected:** with a CFrame as the example, another CFrame goes to the hook, and a UDim2 goes to the original

**How to fix:** Keep the userdata tag and the metatable of the example, and compare both with the argument. Do not compare the values

</details>

**Edge cases (4)**

<details>
<summary>never matches other types</summary>

**Expected:** nil, a number, a string and a table go to the original without an error

**How to fix:** Check for LUA\_TUSERDATA first. A table has a metatable too, but no userdata tag

</details>
<details>
<summary>all Instances are one kind</summary>

**Expected:** with a Folder as the example, a Part goes to the hook, and a CFrame goes to the original

**How to fix:** All Instances share one userdata tag and one metatable. Do not add the class to the comparison, because InstanceTypeFilter does that

</details>
<details>
<summary>shows its index</summary>

**Expected:** ArgumentIndex gives the index of the filter

**How to fix:** Answer this name in \_\_index of the filter object. UserdataType is write-only, because the filter keeps only the kind

</details>
<details>
<summary>refuses an example that is not a userdata</summary>

**Expected:** a number and a table as the example raise an error

**How to fix:** Check the example with luaL\_checktype(L, 2, LUA\_TUSERDATA). A Vector3 is not a userdata in Luau, so it is refused too

</details>
<!-- checks:end -->

## See also

- [`getfilter`](getfilter.md): makes a function that sends each call to one of two functions, as a call filter decides
- [`TypeFilter.new`](TypeFilter.new.md): makes a call filter that matches when one argument has a given type
- [`InstanceTypeFilter.new`](InstanceTypeFilter.new.md): makes a call filter that matches when one argument is an Instance of a given class
