# getcurrentactor

Returns the Actor that the current code runs in, or `nil` on the main state. Source that you send with [runonactor](runonactor.md) uses it to find its own Actor.

**Optional** | Actors | Aliases: `get_current_actor`, `actor.getcurrentactor`

## Syntax

```luau
getcurrentactor(): Actor?
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Current` | `Actor?` | The Actor, or `nil` outside an Actor |

## Behavior

- In code from `runonactor`, the result is the Actor that you gave to `runonactor`.
- A coroutine gives the same result as the code that made it.
- On the main state the result is `nil`, also after you used an Actor.

## Errors

None.

## Example

```luau
print(getcurrentactor()) --> nil

runonactor(getactors()[1], [[
    print(getcurrentactor().ClassName) --> Actor
]])
```

## Notes for executor developers

This is [getactorfromthread](getactorfromthread.md) for the thread that calls. Read the Actor reference in the extra space of `L`, lock it, and push it with `pushInstance`. Push `nil` when the reference is empty.

Common mistakes:

- A stored "last Actor" gives an Actor on the main state.
- A list of the threads that `runonactor` made does not know a coroutine.

## What finalUNC checks

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| gives the Actor that runs the code | Core | in an Actor, the result is that Actor | Read the Actor reference in the extra space of the calling thread, lock it, and push it with pushInstance. A new userdata for the same Actor is not equal to the Instance of the game |
| gives nil on the main state | Core | nil outside an Actor, also after an Actor ran code | Return nil when the calling thread has no Actor reference. Do not return the last Actor that you used |
| works in a coroutine in an Actor | Strict | a new coroutine in the Actor gives the same Actor | Read the extra space of the thread that calls, which the userthread callback of the engine fills from its parent. Do not search a list that has only the threads that the executor made |
<!-- checks:end -->

## See also

- [getactorfromthread](getactorfromthread.md): the same for any thread
- [isparallel](isparallel.md): tells the phase and not the Actor
