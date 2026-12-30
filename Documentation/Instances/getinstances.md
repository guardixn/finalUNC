# getinstances

Returns a list of all Instances that Luau has a reference to, also those that are not in the game tree.

**Standard** | [Instances](../README.md#instances) | Also named `get_instances`

## Syntax

```luau
getinstances(): {Instance}
```

## Example

```luau
local Part = Instance.new("Part")

print(table.find(game:GetDescendants(), Part)) --> nil
print(table.find(getinstances(), Part) ~= nil) --> true
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `List` | `{Instance}` | A new array |

## Behavior

- Instances with and without a parent are in the list.
- The entries are the normal references, so `==` and `table.find` work.
- Each call reads the current state. An old list does not change.
- Most executors read the instance cache. An Instance that no script ever touched can be missing there. Lynx also walks the game tree. For the full game tree, use `game:GetDescendants()`.
- Engine objects that are not Instances, such as an `EditableImage`, can be in the list.
- The order is not defined.

## How to build it

1. Get the cache table of `RBX::Instance::pushInstance` from the registry. The key is the address of `pushInstance` as a light userdata.
2. Go through it with `lua_next`.
3. Copy each value into a new table with a counter and `lua_rawseti`.

Common mistakes:

- `game:GetDescendants()` is returned. It cannot have an Instance without a parent.
- The cache table itself is returned. `#List` is 0, and a write to it breaks the engine.
- The garbage collector list is used without a check of the userdata tag, so CFrames and signals get in.
- New references are made, so `==` and `table.find` fail.

## What finalUNC checks

The Instance that finalUNC looks for comes from `Instance:Clone()`. A script that only writes down what `Instance.new` returns does not know it. In the finalUNC lobby, a game script holds a Folder without a parent, and only the server knows its name.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getinstances"}}
```

**Core checks (3)**

<details>
<summary>finds an Instance with no parent</summary>

**Expected:** the list has a copy from Instance:Clone() that was never in the game tree, as the same reference

**How to fix:** Copy the values of the instance cache in the registry. game:GetDescendants() cannot find an Instance that has no parent

</details>
<details>
<summary>finds an Instance in workspace</summary>

**Expected:** the list has a folder that is in workspace, as the same reference

**How to fix:** Do not filter by Parent. That filter belongs only to getnilinstances

</details>
<details>
<summary>finds what a game script hid</summary>

**Expected:** in the lobby, the list has a Folder that only the script Vault holds and that never had a parent. The server knows its name

**How to fix:** Read the instance cache of the Luau state that runs the game scripts. A list of the Instances that your own scripts made is not enough

</details>

**Edge cases (2)**

<details>
<summary>result is an array that has only Instances</summary>

**Expected:** the keys are 1 to n with no holes, and each value is an Instance or another engine Object

**How to fix:** Write to a new table with a counter and lua\_rawseti. Do not return the cache table itself, and skip each userdata that does not have the Instance tag

</details>
<details>
<summary>each call reads the current state</summary>

**Expected:** an Instance that is made after the first call is only in the second list

**How to fix:** Build a new table on each call. Do not keep a list from startup, and do not return the same table again

</details>
<!-- checks:end -->

## See also

- [getnilinstances](getnilinstances.md): only Instances without a parent
- [getinstancecache](../Cache/getinstancecache.md): the cache table itself
