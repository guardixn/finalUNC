# getactorthreads

Returns one handle for each Actor state. Give a handle to [runonthread](../Threads/runonthread.md) to run code in a state, also when its Actor is gone.

**Optional** | [Actors](../README.md#actors) | Also named `get_actor_threads`, `actor.getactorthreads`

## Syntax

```luau
getactorthreads(): {thread}
```

## Example

```luau
for _, Handle in getactorthreads() do
    runonthread(Handle, [[
        print("hello from", getcurrentactor()) --> hello from Actor
    ]])
end
```

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Handles` | `{thread}` | One entry for each Actor state. Real, Athena and Lynx give threads. Potassium documents `userdata`. Saiko gives [LuaStateProxy](LuaStateProxy.new.md) objects |

## Behavior

- The list has at least one entry while an Actor runs code.
- The main state and its coroutines are not in the list.
- Roblox can put more than one Actor in one state, so there can be fewer handles than Actors. In Studio with Roblox 0.751, this starts after 64 states.

## How to build it

1. Read the Actor states in `ScriptContext`. The thread list of one VM shows only the coroutines of that VM.
2. Push the main thread of each state.
3. Let `runonthread` accept a thread with another `global_State`.

> [!WARNING]
> A thread of another VM is a foreign object. The collector of the current VM must not mark it. If it does, the client crashes later, and no check can find the reason. Use an opaque handle, or skip threads with another `global_State` in the mark code.

## What finalUNC checks

If this name and [getactorstates](getactorstates.md) are one function, only one of the two entries counts.

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getactorthreads"}}
```

**Core checks (1)**

<details>
<summary>lists the states of running Actors</summary>

**Expected:** at least one entry while an Actor runs code, and each entry is a thread or a state object

**How to fix:** Walk the Actor state list of ScriptContext on each call and push the main thread of each state. An Instance belongs in getactors, not here

</details>

**Edge cases (2)**

<details>
<summary>does not list threads of the main state</summary>

**Expected:** the current thread and a new coroutine are not in the list

**How to fix:** Read only the Actor states of ScriptContext. Do not reuse the list of getallthreads, because it also has the coroutines of the main VM

</details>
<details>
<summary>a handle works with runonthread</summary>

**Expected:** runonthread can start code with a handle, and that code runs in another state than the main state

**How to fix:** Let runonthread accept a thread of another global\_State. Make the new thread from the given handle with lua\_newthread, so it gets the Actor of the handle, and do not compare the handle with the current VM

</details>
<!-- checks:end -->

## See also

- [runonthread](../Threads/runonthread.md): runs code with a handle
- [getactorfromthread](getactorfromthread.md): finds the Actor of a thread
