# isparallel

Tells if the current code runs in a parallel phase. In that phase, code must not change Instances, so check it before you do.

**Extended** | Actors | Aliases: `is_parallel`, `checkparallel`, `check_parallel`

## Syntax

```luau
isparallel(): boolean
```

## Parameters

None.

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `IsParallel` | `boolean` | `true` in a parallel phase, `false` in a serial phase |

## Behavior

- On the main state it is `false`.
- In an Actor it is `true` after `task.desynchronize` and `false` after `task.synchronize`.
- It is `true` in a callback of `RBXScriptSignal:ConnectParallel`.
- A coroutine runs in the phase of the code that resumes it.
- It tells nothing about the Actor. Use [getcurrentactor](getcurrentactor.md) for that.
- At the start of code from `runonactor`, the phase differs between executors.

## Errors

None.

## Example

```luau
print(isparallel()) --> false

runonactor(getactors()[1], [[
    task.desynchronize()
    local During = isparallel()

    task.synchronize()
    print(During, isparallel()) --> true false
]])
```

## Notes for executor developers

Read the execution phase of the DataModel, or the flag that the scheduler sets while it runs a parallel thread. Push it with `lua_pushboolean`.

Common mistakes:

- The function returns true for each thread with an Actor. Actor code also runs in the serial phase.
- A wrapper around `task.desynchronize` and `task.synchronize` keeps its own flag. The engine starts `ConnectParallel` callbacks without these functions.
- The flag is stored for each coroutine.

## What finalUNC checks

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
| Check | Level | Expected result | How to fix a failure |
| --- | --- | --- | --- |
| is false on the main state | Core | exactly false outside an Actor | Return a boolean with lua_pushboolean and return 1 value. The main state never runs in a parallel phase |
| follows the phase | Core | false in the serial phase, true after task.desynchronize, and false again after task.synchronize | Read the execution phase of the DataModel, or the parallel flag that the scheduler sets while it runs the thread. The Actor pointer of the thread is not enough, because Actor code also runs in the serial phase |
| is true in a ConnectParallel callback | Strict | true in the callback, with no call to task.desynchronize | Read the flag of the engine. A wrapper around task.desynchronize and task.synchronize does not see a callback that the engine starts in the parallel phase |
| is true in a coroutine of parallel code | Strict | true in a new coroutine that parallel code resumes | Do not store the flag for each coroutine. A coroutine runs in the phase of the code that resumes it, so read the phase of the DataModel |
<!-- checks:end -->

## See also

- [getcurrentactor](getcurrentactor.md): tells if the code is in an Actor
- [runonactor](runonactor.md): starts code in an Actor
