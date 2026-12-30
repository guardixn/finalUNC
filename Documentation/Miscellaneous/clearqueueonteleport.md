# clearqueueonteleport

Removes all code that waits for the next teleport. Use it before you queue a new version of a script, so that the old version does not run too.

**Standard** | [Miscellaneous](../README.md#miscellaneous) | Also named `clearteleportqueue`, `clear_teleport_queue`, `syn.clear_teleport_queue`, `clear_queue_on_teleport`, `clear_tp_queue`, `cleartpqueue`, `clearteleportscript`

## Syntax

```luau
clearqueueonteleport(): ()
```

## Example

```luau
queueonteleport("print('version 1')")
clearqueueonteleport()
queueonteleport("print('version 2')")

game:GetService("TeleportService"):Teleport(game.PlaceId) --> version 2 (after the teleport)
```

## Behavior

- Each code from [queueonteleport](queueonteleport.md) is removed, also code from other scripts.
- A call with an empty queue has no effect.
- New code can be queued right after the call.

## How to build it

Clear the native list from which the code runs. A Luau copy of the list changes nothing. Remove every entry, not only the last one.

> [!NOTE]
> The checks need [getteleportqueue](getteleportqueue.md) or the `Teleport` setting. Without both they are skipped: a call would remove the code of the user, and nobody could see the result.

The checks add only a comment, such as `-- Kdwqmzo`, and put the old queue back. Without the `Teleport` setting, a good result is shown as skipped, because nobody saw if the code runs. [queueonteleport](queueonteleport.md) describes the test with a real teleport.

## What finalUNC checks

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"clearqueueonteleport"}}
```

**Core checks (2)**

<details>
<summary>empties the queue</summary>

**Expected:** getteleportqueue is empty after two codes were queued and the queue was cleared. With Teleport = true, the queue is also proven by a teleport

**How to fix:** Clear the whole list, not only its last entry, and clear the list that queueonteleport fills

</details>
<details>
<summary>removed code does not run after a teleport</summary>

**Expected:** code that was queued before the call does not run in the new game session

**How to fix:** Clear the native list from which the code runs after a teleport. Clearing a Luau table that is only a copy has no effect

</details>

**Edge cases (2)**

<details>
<summary>accepts an empty queue</summary>

**Expected:** a second call right after the first one does not raise an error

**How to fix:** Return at once when the list is empty. Do not remove the first or last entry of an empty list

</details>
<details>
<summary>the queue works after it was cleared</summary>

**Expected:** code that is queued after the call is in the queue

**How to fix:** Empty the list and keep it. Do not free it and do not set a flag that blocks later codes

</details>
<!-- checks:end -->

## See also

- [queueonteleport](queueonteleport.md)
- [getteleportqueue](getteleportqueue.md)
