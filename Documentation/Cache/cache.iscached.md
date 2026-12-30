# cache.iscached

Tells if an Instance is in the instance cache, the table with the references that the engine gives to scripts.

**Standard** | [Cache](../README.md#cache) | Also named `iscached`, `iscache`

## Syntax

```luau
cache.iscached(Object: Instance): boolean
```

## Example

```luau
local Part = Instance.new("Part")

print(cache.iscached(Part)) --> true
cache.invalidate(Part)
print(cache.iscached(Part)) --> false
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `Instance` | The Instance to look for |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Cached` | `boolean` | `true` if the cache has an entry for the Instance |

## Behavior

- An Instance that you just made or looked up is in the cache. It does not need a parent.
- After [cache.invalidate](cache.invalidate.md) the result is `false`, until something looks the Instance up again.
- The call does not put the Instance into the cache.
- For a clone from [cloneref](../Instances/cloneref.md), some executors look for the object and give `true`. Others look for this exact reference and give `false`. finalUNC does not test it.

## Errors

| When | What happens |
| --- | --- |
| `Object` is not an Instance | An error or `false` |
| The executor cannot find the cache | Lynx returns no value |

## How to build it

1. Get the cache table from the registry, as in [cache.invalidate](cache.invalidate.md).
2. Read the entry of the C++ pointer with `lua_rawget`.
3. Push `!lua_isnil(L, -1)` as a boolean.

Common mistakes:

- `pushInstance` does the lookup. It adds the Instance to the cache, so the answer is always `true`.
- The function tests if the Instance is in the game tree.
- A private list of invalidated Instances gives the answer. It is wrong after the next lookup.

## What finalUNC checks

Only [cache.invalidate](cache.invalidate.md) can take an Instance out of the cache. If it does not work in your executor, nothing shows whether the answer is right, and the main check is skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"cache.iscached"}}
```

**Core checks (1)**

<details>
<summary>follows cache.invalidate</summary>

**Expected:** exactly true before cache.invalidate, and exactly false after it

**How to fix:** Read the real cache table of the engine, the same one that cache.invalidate changes. Do not return a constant

</details>

**Edge cases (5)**

<details>
<summary>new Instance is cached</summary>

**Expected:** exactly true for a part with no parent and for a folder in workspace

**How to fix:** Look up the C++ pointer in the cache table and push true if the value is not nil. The Parent of the Instance has no effect

</details>
<details>
<summary>call does not fill the cache</summary>

**Expected:** a second call after cache.invalidate still gives false

**How to fix:** Read the table with lua\_rawget. pushInstance adds the Instance to the cache again

</details>
<details>
<summary>new lookup is cached again</summary>

**Expected:** true for the new reference from FindFirstChild after cache.invalidate

**How to fix:** Do not keep a list of invalidated Instances. The lookup puts a new entry into the cache, and only the cache has the answer

</details>
<details>
<summary>other Instances stay cached</summary>

**Expected:** true for a second part after cache.invalidate of the first one

**How to fix:** Look up the pointer of the given Instance. Do not use one flag for all Instances

</details>
<details>
<summary>value that is not an Instance is never cached</summary>

**Expected:** an error or false for nil, a number, a string and a table

**How to fix:** Check the Instance tag of the argument first, and raise an argument error if it is wrong

</details>
<!-- checks:end -->

## See also

- [cache.invalidate](cache.invalidate.md): removes the entry
- [getinstancecache](getinstancecache.md): the whole table
