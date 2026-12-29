# getnilinstances

Returns a list of the Instances that Luau has a reference to and that have no parent. Games often keep scripts and modules there to hide them.

**Standard** | Instances | Alias: `get_nil_instances`

## Syntax

```luau
getnilinstances(): {Instance}
```

## Parameters

None.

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

## Errors

None.

## Example

```luau
local Part = Instance.new("Part")

print(table.find(getnilinstances(), Part) ~= nil) --> true

Part.Parent = workspace
print(table.find(getnilinstances(), Part)) --> nil
Part:Destroy()
```

## Notes for executor developers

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
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| finds an Instance with no parent | Core | the list has a copy from Instance:Clone() that never had a parent, as the same reference | Go through the instance cache and keep each Instance whose Parent is null. Do not wait for AncestryChanged or DescendantRemoving, because they never fire for this part |
| leaves out an Instance in workspace | Core | the list has a part with no parent, and does not have a folder in workspace | Test the Parent of each entry. This function is not a second name for getinstances |
| finds what a game script hid | Core | in the lobby, the list has a Folder that only the script Vault holds and that never had a parent. The server knows its name | Read the instance cache of the Luau state that runs the game scripts, and keep each entry whose Parent is null |
| follows a change of Parent | Strict | a folder leaves the list when it goes into workspace, and comes back when Parent is nil again | Read the current Parent on each call. Do not keep a list or a flag from an earlier time |
| has no descendant of game | Strict | IsDescendantOf(game) is not true for any entry | Filter each entry by its Parent, also services and Instances of the engine |
| result is an array that has only Instances | Strict | the keys are 1 to n with no holes, and each value is an Instance or another engine Object | Increase the index only when you add an entry. If you use the loop index of the cache, each skipped Instance leaves a hole |
<!-- checks:end -->

## See also

- [getinstances](getinstances.md): all Instances that Luau knows
