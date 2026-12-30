# getnilinstances

Returns a list of the Instances that Luau has a reference to and that have no parent. Games often keep scripts and modules there to hide them.

**Standard** | [Instances](../README.md#instances) | Also named `get_nil_instances`

## Syntax

```luau
getnilinstances(): {Instance}
```

## Example

```luau
local Part = Instance.new("Part")

print(table.find(getnilinstances(), Part) ~= nil) --> true

Part.Parent = workspace
print(table.find(getnilinstances(), Part)) --> nil
Part:Destroy()
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `List` | `{Instance}` | A new array |

## Behavior

- An Instance that never had a parent is in the list. One that is in the game tree is not.
- Each call reads the current state.
- For a child of an object without a parent, executors differ. Most list only Instances whose own `Parent` is nil. Others list everything outside `game`.
- `game` has no parent. It can be in the list or not.
- Engine objects that are not Instances can be in the list. The order is not defined.

## How to build it

1. Go through the instance cache, as in [getinstances](getinstances.md).
2. Keep each entry whose parent pointer is null.
3. Count only the entries that you keep.

Common mistakes:

- It is only another name for `getinstances`.
- Instances are collected from `DescendantRemoving` or `AncestryChanged`. These events never fire for an Instance that never had a parent.
- The loop index of the cache is used for the result, so each skipped entry leaves a hole.

## What finalUNC checks

The Instance that finalUNC looks for comes from `Instance:Clone()`. A script that only writes down what `Instance.new` returns does not know it. In the finalUNC lobby, a game script holds a Folder without a parent, and only the server knows its name.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getnilinstances"}}
```

**Core checks (3)**

<details>
<summary>finds an Instance with no parent</summary>

**Expected:** the list has a copy from Instance:Clone() that never had a parent, as the same reference

**How to fix:** Go through the instance cache and keep each Instance whose Parent is null. Do not wait for AncestryChanged or DescendantRemoving, because they never fire for this part

</details>
<details>
<summary>leaves out an Instance in workspace</summary>

**Expected:** the list has a part with no parent, and does not have a folder in workspace

**How to fix:** Test the Parent of each entry. This function is not a second name for getinstances

</details>
<details>
<summary>finds what a game script hid</summary>

**Expected:** in the lobby, the list has a Folder that only the script Vault holds and that never had a parent. The server knows its name

**How to fix:** Read the instance cache of the Luau state that runs the game scripts, and keep each entry whose Parent is null

</details>

**Edge cases (3)**

<details>
<summary>follows a change of Parent</summary>

**Expected:** a folder leaves the list when it goes into workspace, and comes back when Parent is nil again

**How to fix:** Read the current Parent on each call. Do not keep a list or a flag from an earlier time

</details>
<details>
<summary>has no descendant of game</summary>

**Expected:** IsDescendantOf(game) is not true for any entry

**How to fix:** Filter each entry by its Parent, also services and Instances of the engine

</details>
<details>
<summary>result is an array that has only Instances</summary>

**Expected:** the keys are 1 to n with no holes, and each value is an Instance or another engine Object

**How to fix:** Increase the index only when you add an entry. If you use the loop index of the cache, each skipped Instance leaves a hole

</details>
<!-- checks:end -->

## See also

- [getinstances](getinstances.md): all Instances that Luau knows
