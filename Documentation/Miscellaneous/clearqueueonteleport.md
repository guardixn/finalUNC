# clearqueueonteleport

Removes all code that waits for the next teleport. Use it before you queue a new version of a script, so that the old version does not run too.

**Extended** | Miscellaneous | Aliases: `clearteleportqueue`, `clear_teleport_queue`, `syn.clear_teleport_queue`, `clear_queue_on_teleport`, `clear_tp_queue`, `cleartpqueue`, `clearteleportscript`

## Syntax

```luau
clearqueueonteleport(): ()
```

## Parameters

None.

## Returns

Nothing.

## Behavior

- Each code from [queueonteleport](queueonteleport.md) is removed, also code from other scripts.
- A call with an empty queue has no effect.
- New code can be queued right after the call.

## Errors

The function raises no errors.

## Example

```luau
queueonteleport("print('version 1')")
clearqueueonteleport()
queueonteleport("print('version 2')")

game:GetService("TeleportService"):Teleport(game.PlaceId) --> version 2 (after the teleport)
```

## Notes for executor developers

Clear the native list from which the code runs. A Luau copy of the list changes nothing. Remove every entry, not only the last one.

> [!NOTE]
> The checks need [getteleportqueue](getteleportqueue.md) or the `Teleport` setting. Without both they are skipped: a call would remove the code of the user, and nobody could see the result.

The checks add only a comment, such as `-- Kdwqmzo`, and put the old queue back. Without the `Teleport` setting, a good result is shown as skipped, because nobody saw if the code runs. [queueonteleport](queueonteleport.md) describes the test with a real teleport.

## What finalUNC checks

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| empties the queue | Core | getteleportqueue is empty after two codes were queued and the queue was cleared. With Teleport = true, the queue is also proven by a teleport | Clear the whole list, not only its last entry, and clear the list that queueonteleport fills |
| accepts an empty queue | Strict | a second call right after the first one does not raise an error | Return at once when the list is empty. Do not remove the first or last entry of an empty list |
| the queue works after it was cleared | Strict | code that is queued after the call is in the queue | Empty the list and keep it. Do not free it and do not set a flag that blocks later codes |
| removed code does not run after a teleport | Core | code that was queued before the call does not run in the new game session | Clear the native list from which the code runs after a teleport. Clearing a Luau table that is only a copy has no effect |
<!-- checks:end -->

## See also

- [queueonteleport](queueonteleport.md)
- [getteleportqueue](getteleportqueue.md)
