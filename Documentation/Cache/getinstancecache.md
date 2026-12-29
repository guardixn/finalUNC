# getinstancecache

Returns the table that the engine uses as the instance cache. Use it to watch the cache itself. For a list of Instances, use [getinstances](../Instances/getinstances.md).

**Extended** | Cache | Aliases: `get_instance_cache`, `getinstancelist`

## Syntax

```luau
getinstancecache(): {[any]: Instance}
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Cache` | `{[any]: Instance}` | The live table. Each key is a pointer to a C++ object, as a light userdata |

## Behavior

- The result is the real table, not a copy. Each call gives the same one, and it follows all later changes.
- It is not an array. `#` means nothing here, so use a `for` loop.
- It can also hold engine objects that are not Instances, such as an `EditableImage`.
- The table is weak. An Instance that no script holds can leave it at any garbage collection.

> [!WARNING]
> Do not write to this table. A wrong value goes to each script that looks up that Instance.

## Errors

None.

## Example

```luau
local Part = Instance.new("Part")

local function IsInCache()
    for _, Object in getinstancecache() do
        if Object == Part then
            return true
        end
    end

    return false
end

print(IsInCache()) --> true
cache.invalidate(Part)
print(IsInCache()) --> false
```

## Notes for executor developers

1. Push the address of `RBX::Instance::pushInstance` as a light userdata.
2. Call `lua_rawget` on the registry.
3. Return the table that you get.

Common mistakes:

- The array of `getinstances` comes back. Its keys are numbers, and it does not follow later changes.
- A copy of the table comes back. It misses each Instance that is made after the call.
- A wrong registry key gives a table with other types, such as signals or enums.

## What finalUNC checks

finalUNC gets the table first and then makes a part with `Instance:Clone()`. The part must be in this same table. A copy of the cache and a list of the results of `Instance.new` do not have it.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gets each new Instance | Core | a copy that Instance:Clone() makes after the call is a value of the same table, as the same reference | Push the table that the registry holds under the light userdata key of pushInstance. The engine writes each new reference to it, so a copy of the table or a list of your own misses it |
| each value is an engine object | Strict | each value is an Instance or another engine Object, such as an EditableImage, and there is at least one value | Make sure that you read the correct registry key. The registry also holds tables for signals, enums and modules |
| keys are not list positions | Strict | the key of a part is a pointer value and not a number | Return the cache table itself, not the array that getinstances makes |
| each call gives the same table | Strict | the results of two calls are equal (==) | Push the registry table and do not copy it. A copy uses memory for each call and does not follow later changes |
| table follows cache.invalidate | Strict | a part goes out of the same table when cache.invalidate removes it | Return the table that cache.invalidate changes. If the part stays, one of the two functions works on a copy or on a wrong table |
<!-- checks:end -->

## See also

- [getinstances](../Instances/getinstances.md): a normal list
- [cache.iscached](cache.iscached.md): looks for one Instance
