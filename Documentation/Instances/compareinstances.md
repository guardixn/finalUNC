# compareinstances

Tells if two references point to the same Instance. Use it when one of them comes from [cloneref](cloneref.md), because `==` is false for a clone.

**Standard** | [Instances](../README.md#instances) | Also named `compare_instances`

## Syntax

```luau
compareinstances(First: Instance, Second: Instance): boolean
```

## Example

```luau
local Part = Instance.new("Part")
local Clone = cloneref(Part)

print(Part == Clone) --> false
print(compareinstances(Part, Clone)) --> true
print(compareinstances(Part, Instance.new("Part"))) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `First` | `Instance` | The first reference |
| `Second` | `Instance` | The second reference |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Same` | `boolean` | `true` if both references point to one object |

## Behavior

- The order of the arguments has no effect.
- Two different objects give `false`, even with the same class, name and properties.
- A reference from before [cache.invalidate](../Cache/cache.invalidate.md) and one from after it give `true`.

## Errors

| When | What happens |
| --- | --- |
| One of the arguments is a table | An error |
| One of the arguments is another value that is not an Instance | An error or `false`, but never `true`, not even for two equal strings |

## How to build it

1. Check that both arguments are Instances.
2. Read the C++ pointer at the start of each userdata.
3. Compare the pointers and return the result with `lua_pushboolean`.

Common mistakes:

- `lua_equal` or `lua_rawequal` does the work. An Instance has no `__eq`, so both compare the userdata and give `false` for a clone.
- Names or `GetFullName` are compared. Two objects can have the same path.
- The function looks for the references in the instance cache. A reference outside the cache is still valid.

## What finalUNC checks

A comparison with `==` is right until there are two references to one Instance. finalUNC gets the second one from [cloneref](cloneref.md) or [cache.invalidate](../Cache/cache.invalidate.md). If both do not work, the main checks are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"compareinstances"}}
```

**Core checks (2)**

<details>
<summary>original and clone give true</summary>

**Expected:** an Instance and its cloneref give exactly true, in both argument orders

**How to fix:** Do not use == or lua\_rawequal, because they compare the userdata. Read the C++ pointer that is stored in each userdata, compare the pointers, and return the result with lua\_pushboolean

</details>
<details>
<summary>two equal-looking Instances give false</summary>

**Expected:** two different parts with the same name and the same properties give exactly false, also when one of them is a clone

**How to fix:** Compare the object pointers. Do not compare Name, ClassName, GetFullName or property values, and do not return true because one argument is a clone

</details>

**Edge cases (6)**

<details>
<summary>two clones give true</summary>

**Expected:** two clones of one part give true, although no argument is the original

**How to fix:** Compare only the two pointers. Do not look up one argument in a list of your clones

</details>
<details>
<summary>same reference gives true</summary>

**Expected:** an Instance compared with itself gives exactly true

**How to fix:** Do not treat equal arguments as an error. The two pointers are equal, so the result is true

</details>
<details>
<summary>old and new reference give true after cache.invalidate</summary>

**Expected:** a reference from before cache.invalidate and a new lookup give true

**How to fix:** Do not search the instance cache for the answer. The old reference is not in the cache any more, but its pointer is still correct

</details>
<details>
<summary>values that are not Instances are never equal Instances</summary>

**Expected:** an error or false, also when both arguments are the same string or table

**How to fix:** Check that both arguments are Instances before you compare. Raise an argument error if one is not

</details>
<details>
<summary>a table raises an error</summary>

**Expected:** two tables, and a part with a table, each raise an error

**How to fix:** Call luaL\_checkudata or luaL\_argerror for both arguments. A plain false hides that the script passed a wrong value

</details>
<details>
<summary>other userdata is never an equal Instance</summary>

**Expected:** an error or false for a CFrame and for a signal, compared with themselves

**How to fix:** lua\_isuserdata is true for each Roblox type. Compare lua\_userdatatag, or the metatable, with those of an Instance first

</details>
<!-- checks:end -->

## See also

- [cloneref](cloneref.md): makes a second reference
- [cache.invalidate](../Cache/cache.invalidate.md): another way to get two references
