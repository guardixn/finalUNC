# getactorfromthread

Returns the Actor that a thread runs in, or `nil` for a thread of the main state. A hook can use it to find out which Actor made a call.

**Optional** | [Actors](../README.md#actors) | Also named `get_actor_from_thread`, `getthreadactor`, `get_thread_actor`, `getactorfromstate`, `actor.getactorfromthread`

## Syntax

```luau
getactorfromthread(Target: thread): Actor?
```

## Example

```luau
print(getactorfromthread(coroutine.running())) --> nil

for _, Thread in getactorthreads() do
    print(getactorfromthread(Thread)) --> Actor
end
```

## Parameters

| Name | Type | Description |
| --- | --- | --- |
| `Target` | `thread` | The thread to look at. On Lynx you can leave it out to use the current thread |

## Returns

| Name | Type | Description |
| --- | --- | --- |
| `Owner` | `Actor?` | The Actor of the thread, or `nil` |

## Behavior

- The result is the Instance of the game, so `==` works.
- A coroutine belongs to the Actor of the code that made it.
- Two Actors can share one VM. Each thread still gives its own Actor.
- The result is `nil` when the Actor is freed.

## Errors

The function raises an error if `Target` is a table, an Instance or another value that is not a thread.

## How to build it

1. Check the type with `luaL_checktype(L, 1, LUA_TTHREAD)`. For another type, `lua_tothread` gives a null pointer.
2. Read the extra space of the given thread, not of the state that calls.
3. Lock the weak Actor pointer, and push the Actor with `pushInstance`.

The engine fills the extra space of a new coroutine in the `userthread` callback, so coroutines need no extra work.

> [!TIP]
> Do not keep a map from `global_State` to an Actor. It gives the wrong Actor as soon as two Actors share a VM.

## What finalUNC checks

The check with two Actors finds the map mistake only if Roblox puts both Actors in one VM. In Studio with Roblox 0.751, this happens only after a game has 64 Actor VMs.

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"getactorfromthread"}}
```

**Core checks (2)**

<details>
<summary>gives the Actor of a thread in an Actor</summary>

**Expected:** in an Actor, the result for the current thread is that Actor

**How to fix:** Read the Actor reference in the extra space of the given thread, lock it, and push it with pushInstance. A new userdata for the same Actor is not equal to the Instance of the game

</details>
<details>
<summary>gives nil for a thread of the main state</summary>

**Expected:** nil for the current thread and for a new coroutine, also after an Actor ran code

**How to fix:** Return nil when the Actor reference of the thread is empty. Do not return the last Actor that you used

</details>

**Edge cases (4)**

<details>
<summary>works for a coroutine in an Actor</summary>

**Expected:** a new coroutine in the Actor gives the same Actor

**How to fix:** Read the extra space of the coroutine, which the userthread callback of the engine fills from its parent. Do not search a list that has only the threads that the executor made

</details>
<details>
<summary>does not mix two Actors</summary>

**Expected:** Actor A still gives A after code ran in Actor B

**How to fix:** Do not keep a map from global\_State to one Actor. Roblox can put more than one Actor in the same VM, so only the reference in the thread itself is correct

</details>
<details>
<summary>uses its argument and not the current thread</summary>

**Expected:** from the main state, the threads of getactorthreads give Actors

**How to fix:** Read the lua\_State from argument 1 with lua\_tothread. If you read the state that calls you, the result is always nil on the main state

</details>
<details>
<summary>refuses a value that is not a thread</summary>

**Expected:** an error for a table and for an Instance. Nil is not tested, because on Lynx it means the current thread

**How to fix:** Check argument 1 with luaL\_checktype(L, 1, LUA\_TTHREAD). lua\_tothread gives a null pointer for other types, and reading its extra space crashes the client

</details>
<!-- checks:end -->

## See also

- [getcurrentactor](getcurrentactor.md): the same for the current thread
- [getactorthreads](getactorthreads.md): a thread of each Actor state
