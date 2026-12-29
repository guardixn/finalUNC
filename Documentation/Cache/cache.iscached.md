# cache.iscached

Tells if an Instance is in the instance cache, the table with the references that the engine gives to scripts.

**Standard** | Cache | Aliases: `iscached`, `iscache`

## Syntax

```luau
cache.iscached(Object: Instance): boolean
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

## Example

```luau
local Part = Instance.new("Part")

print(cache.iscached(Part)) --> true
cache.invalidate(Part)
print(cache.iscached(Part)) --> false
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| follows cache.invalidate | Core | exactly true before cache.invalidate, and exactly false after it | Read the real cache table of the engine, the same one that cache.invalidate changes. Do not return a constant |
| new Instance is cached | Strict | exactly true for a part with no parent and for a folder in workspace | Look up the C++ pointer in the cache table and push true if the value is not nil. The Parent of the Instance has no effect |
| call does not fill the cache | Strict | a second call after cache.invalidate still gives false | Read the table with lua_rawget. pushInstance adds the Instance to the cache again |
| new lookup is cached again | Strict | true for the new reference from FindFirstChild after cache.invalidate | Do not keep a list of invalidated Instances. The lookup puts a new entry into the cache, and only the cache has the answer |
| other Instances stay cached | Strict | true for a second part after cache.invalidate of the first one | Look up the pointer of the given Instance. Do not use one flag for all Instances |
| value that is not an Instance is never cached | Strict | an error or false for nil, a number, a string and a table | Check the Instance tag of the argument first, and raise an argument error if it is wrong |
<!-- checks:end -->

## See also

- [cache.invalidate](cache.invalidate.md): removes the entry
- [getinstancecache](getinstancecache.md): the whole table
