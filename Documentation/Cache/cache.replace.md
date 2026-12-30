# cache.replace

Changes the reference that the engine gives for an Instance. Each later lookup of `Object` gives `NewObject`.

**Standard** | [Cache](../README.md#cache) | Also named `cachereplace`

## Syntax

```luau
cache.replace(Object: Instance, NewObject: Instance): ()
```

## Example

```luau
local Folder = Instance.new("Folder")
local Part = Instance.new("Part")
local Fire = Instance.new("Fire")

Part.Name = "Child"
Part.Parent = Folder

cache.replace(Part, Fire)
print(Folder:FindFirstChild("Child").ClassName) --> Fire

cache.replace(Part, Part)
print(Folder:FindFirstChild("Child").ClassName) --> Part
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Object` | `Instance` | The Instance whose cache entry changes |
| `NewObject` | `Instance` | The Instance that lookups give from now on. Its class can be different |

## Behavior

- `FindFirstChild`, `GetChildren`, `Parent` and all other lookups give `NewObject` in place of `Object`.
- The game tree stays the same. `Object` keeps its parent, and `NewObject` does not move.
- A lookup of `NewObject` still gives `NewObject`.
- `cache.replace(Object, Object)` puts the original reference back.
- In most executors your old variable for `Object` does not change. The documents disagree, so do not depend on it.

> [!WARNING]
> Game scripts get the replacement too. Never use this function with `game`, and use your own objects to try it.

## Errors

| When | What happens |
| --- | --- |
| `Object` is not an Instance | An error |
| `NewObject` is nil, a string or a table | An error |
| `NewObject` is another userdata, such as a CFrame | An error in most executors. Lynx stores it |

## How to build it

1. Check both arguments before you touch the cache.
2. Get the cache table from the registry, as in [cache.invalidate](cache.invalidate.md).
3. Write the userdata of argument 2 under the C++ pointer of argument 1.

Common mistakes:

- Only argument 1 is checked. A table as argument 2 goes into the cache, and game scripts get it in place of an Instance.
- The pointer of argument 2 is written into the userdata of argument 1. The lookup still gives the old userdata.
- Both entries are exchanged, or `Parent` is written.
- The call returns early when both arguments are equal. That call must restore the entry.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"cache.replace"}}
```

**Core checks (1)**

<details>
<summary>lookup gives the replacement</summary>

**Expected:** FindFirstChild gives the part before the call, and the Fire object after it

**How to fix:** Write the userdata of argument 2 to the cache table, under the C++ pointer of argument 1. Do not change the pointer in a userdata

</details>

**Edge cases (6)**

<details>
<summary>each kind of lookup gives the replacement</summary>

**Expected:** GetChildren, and Parent of a child, also give the replacement

**How to fix:** Change the cache table that pushInstance uses. A hook of FindFirstChild or \_\_index does not reach the other lookups

</details>
<details>
<summary>game tree does not change</summary>

**Expected:** the replacement still has no parent, and the folder still has one child

**How to fix:** Do not write Parent of the two Instances. This function changes only the cache

</details>
<details>
<summary>replacement keeps its own entry</summary>

**Expected:** a lookup of the second Instance still gives the second Instance

**How to fix:** Write only the entry of argument 1. Do not exchange the two entries

</details>
<details>
<summary>Instance can replace itself</summary>

**Expected:** after cache.replace(Part, Part), the lookup gives the part again

**How to fix:** Read both pointers from the arguments and write the entry each time. Do not return early when the arguments are equal

</details>
<details>
<summary>rejects a value that is not an Instance</summary>

**Expected:** a table, a string or nil as one of the arguments raises an error, and the lookup does not change

**How to fix:** Check the Instance tag of both arguments. If a table goes into the cache, the next lookup gives that table to a game script

</details>
<details>
<summary>rejects other userdata as the first Instance</summary>

**Expected:** a CFrame as argument 1 raises an error, and the lookup of another Instance does not change

**How to fix:** lua\_isuserdata is true for each Roblox type. Compare lua\_userdatatag, or the metatable, with those of an Instance before you read the pointer

</details>
<!-- checks:end -->

## See also

- [cache.invalidate](cache.invalidate.md): removes the entry
- [cache.iscached](cache.iscached.md): tells if there is an entry
