# getcurrentactor

Returns the Actor that the current code runs in, or `nil` on the main state. Source that you send with [runonactor](runonactor.md) uses it to find its own Actor.

**Optional** | [Actors](../README.md#actors) | Also named `get_current_actor`, `actor.getcurrentactor`

## Syntax

```luau
getcurrentactor(): Actor?
```

## Example

```luau
print(getcurrentactor()) --> nil

runonactor(getactors()[1], [[
    print(getcurrentactor().ClassName) --> Actor
]])
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Current` | `Actor?` | The Actor, or `nil` outside an Actor |

## Behavior

- In code from `runonactor`, the result is the Actor that you gave to `runonactor`.
- A coroutine gives the same result as the code that made it.
- On the main state the result is `nil`, also after you used an Actor.

## How to build it

This is [getactorfromthread](getactorfromthread.md) for the thread that calls. Read the Actor reference in the extra space of `L`, lock it, and push it with `pushInstance`. Push `nil` when the reference is empty.

Common mistakes:

- A stored "last Actor" gives an Actor on the main state.
- A list of the threads that `runonactor` made does not know a coroutine.

## What finalUNC checks

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getcurrentactor"}}
```

**Core checks (2)**

<details>
<summary>gives the Actor that runs the code</summary>

**Expected:** in an Actor, the result is that Actor

**How to fix:** Read the Actor reference in the extra space of the calling thread, lock it, and push it with pushInstance. A new userdata for the same Actor is not equal to the Instance of the game

</details>
<details>
<summary>gives nil on the main state</summary>

**Expected:** nil outside an Actor, also after an Actor ran code

**How to fix:** Return nil when the calling thread has no Actor reference. Do not return the last Actor that you used

</details>

**Edge cases (1)**

<details>
<summary>works in a coroutine in an Actor</summary>

**Expected:** a new coroutine in the Actor gives the same Actor

**How to fix:** Read the extra space of the thread that calls, which the userthread callback of the engine fills from its parent. Do not search a list that has only the threads that the executor made

</details>
<!-- checks:end -->

## See also

- [getactorfromthread](getactorfromthread.md): the same for any thread
- [isparallel](isparallel.md): tells the phase and not the Actor
