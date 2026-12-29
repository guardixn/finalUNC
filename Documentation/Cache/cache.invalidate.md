# cache.invalidate

Removes an Instance from the instance cache. The next time Luau asks for it, the engine makes a new reference that is not equal to your old one.

**Standard** | Cache | Alias: `cacheinvalidate`

## Syntax

```luau
cache.invalidate(Object: Instance): ()
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `Instance` | The Instance to take out of the cache |

## Returns

Nothing.

## Behavior

- The next lookup, such as `FindFirstChild` or `Parent`, gives a new reference. `==` with the old one is false.
- Both references work and point to one object, so [compareinstances](../Instances/compareinstances.md) gives `true`.
- Later lookups give the same new reference each time.
- The object keeps its parent, children and properties. Other Instances stay in the cache.
- A second call before the next lookup does nothing in some executors and raises an error in others.

> [!WARNING]
> All scripts of one Luau state share the cache. A game script that compares references can break if you invalidate an Instance of the game. For a private reference, use [cloneref](../Instances/cloneref.md).

## Errors

| When | What happens |
| --- | --- |
| `Object` is not an Instance | An error |

## Example

```luau
local Folder = Instance.new("Folder")
local Part = Instance.new("Part")
Part.Parent = Folder

print(Folder.Part == Part) --> true
cache.invalidate(Part)
print(Folder.Part == Part) --> false
print(compareinstances(Folder.Part, Part)) --> true
```

## Notes for executor developers

1. Check that argument 1 is an Instance, then read the C++ pointer from its userdata.
2. Get the cache table. `RBX::Instance::pushInstance` keeps it in the registry, under its own address as a light userdata.
3. Set the entry of the pointer to nil. `PushInstance` is the address of the engine function:

```cpp
void* Pointer = *static_cast<void**>(lua_touserdata(L, 1));

lua_pushlightuserdata(L, PushInstance);
lua_rawget(L, LUA_REGISTRYINDEX);
lua_pushlightuserdata(L, Pointer);
lua_pushnil(L);
lua_rawset(L, -3);
```

Common mistakes:

- The key is the userdata and not the pointer. The call then has no effect.
- The whole table is cleared. `==` breaks for each Instance and each script in the game.
- The object is destroyed, or the pointer in the old userdata is cleared.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| next lookup gives a new reference | Core | FindFirstChild gives the old reference before the call, and a different one (==) after it | Set the cache entry to nil. The key is a light userdata with the C++ pointer that is stored in the userdata, not the userdata itself |
| old and new reference are the same object | Core | a name that you set through one reference is visible through the other one | Change only the cache table. Do not destroy or copy the Instance, and do not clear the pointer in the old userdata |
| does not change the Instance | Strict | the Instance keeps its parent and its child | Do not call Destroy, Remove or a write to Parent. This function works on the registry of Luau and not on the object |
| later lookups are stable | Strict | two lookups after the call give the same new reference | Remove the entry one time. The next pushInstance must store the new userdata, so do not turn the cache off for this Instance |
| other Instances stay in the cache | Strict | the lookup of a second child still gives its old reference | Remove one key. Do not clear the full table, because that breaks == for each script in the game |
| rejects a value that is not an Instance | Strict | nil, a number, a string and a table each raise an error | Check the Instance tag of the argument before you read the pointer from lua_touserdata |
| rejects other userdata | Strict | a CFrame and a signal each raise an error | lua_isuserdata is true for each Roblox type. Compare lua_userdatatag, or the metatable, with those of an Instance before you read the pointer |
<!-- checks:end -->

## See also

- [cache.iscached](cache.iscached.md): tells if an Instance has an entry
- [cache.replace](cache.replace.md): puts another Instance into the entry
- [cloneref](../Instances/cloneref.md): a second reference that leaves the cache as it was
