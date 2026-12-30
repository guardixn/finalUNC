# getteleportqueue

Returns the code that waits for the next teleport. A script can look for its own code first, so that it does not queue it two times.

**Optional** | [Miscellaneous](../README.md#miscellaneous)

> [!NOTE]
> UNC and sUNC do not describe this function. Wave and Opiumware have it.

## Syntax

```luau
getteleportqueue(): {string}
```

## Example

```luau
local Code = "print('hello from the new place')"

if not table.find(getteleportqueue(), Code) then
    queueonteleport(Code)
end

print(table.find(getteleportqueue(), Code) ~= nil) --> true
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Codes` | `{string}` | The codes in the order in which the scripts queued them. The table is empty when nothing waits. |

## Behavior

- The list has each code from [queueonteleport](queueonteleport.md) with the same text, also from other scripts.
- After [clearqueueonteleport](clearqueueonteleport.md) the list is empty.

## How to build it

Make a new table for each call, and push each code with `lua_pushlstring`. Return an empty table and not nil when nothing waits, so that `#` and a loop work.

The checks never show the codes that they find, and they put the old queue back. They cannot see if this is the list that runs after a teleport. So a good result is shown as skipped until you use the `Teleport` setting, see [queueonteleport](queueonteleport.md).

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getteleportqueue"}}
```

**Core checks (1)**

<details>
<summary>shows new code</summary>

**Expected:** a table that has only strings, and the code after queueonteleport is one of them. With Teleport = true, this code also runs after a teleport

**How to fix:** At each call, make a new table and push each code of the list that queueonteleport fills with lua\_pushlstring. Return an empty table when nothing waits, not nil

</details>

**Edge cases (1)**

<details>
<summary>is empty after the queue was cleared</summary>

**Expected:** a list with 0 entries after clearqueueonteleport

**How to fix:** Read the same native list that clearqueueonteleport empties

</details>
<!-- checks:end -->

## See also

- [queueonteleport](queueonteleport.md)
- [clearqueueonteleport](clearqueueonteleport.md)
