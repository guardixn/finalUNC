# on_actor_added

A `BindableEvent` that fires for each new Actor when its Luau state is ready. Connect to it to run setup code in each Actor that the game adds. Volt and Madium have this form.

**Optional** | [Actors](../README.md#actors)

## Syntax

```luau
on_actor_added: BindableEvent
```

## Example

```luau
on_actor_added.Event:Connect(function(Actor)
    runonactor(Actor, [[print("ready:", getcurrentactor())]]) --> ready: Actor
end)
```

## Parameters

A function that you connect to `Event` gets:

| Name | Type | Description |
| --- | --- | --- |
| `Actor` | `Actor` | The new Actor |

## Returns

`Event:Connect` returns an `RBXScriptConnection`.

## Behavior

- The event fires after the state is ready, so [runonactor](runonactor.md) works in the callback.
- The global is the `BindableEvent`, so connect to its `Event`. The global [on_actor_state_created](on_actor_state_created.md) has `Connect` itself.
- On Volcano, `on_actor_added` is a function: `on_actor_added(Callback)`. finalUNC accepts both forms.
- An Actor that existed before the connection is not reported. Use [getactors](getactors.md) for those.

## Errors

`Connect` raises an error if the argument is not a function.

## How to build it

1. Make the `BindableEvent` when the executor starts, and hold a reference to it.
2. Register your functions in the new state first, then fire. Callbacks usually call `runonactor` at once.
3. Fire for each Actor, also when it shares a VM with another Actor.

## What finalUNC checks

The checks start code in a new Actor and look at the value that arrives. If the event is silent, finalUNC compares the lists of [getactorstates](getactorstates.md) from before and after. A new state without an event is a failure. If your executor cannot show the states, the check is skipped.

In Studio with Roblox 0.751, a new Actor with a script gets its own state until there are 64. After that, Roblox uses the old states again.

These checks count only if [runonactor](runonactor.md#what-finalunc-checks) reaches a real Actor. If it does not, they are skipped.

<!-- checks:start -->
Run only these checks:

```lua
shared.finalUNC = {Only = {"on_actor_added"}}
```

**Core checks (2)**

<details>
<summary>accepts a listener</summary>

**Expected:** on\_actor\_added.Event:Connect accepts a function. A function that takes the listener passes too, as Volcano documents it

**How to fix:** Make one BindableEvent when the executor starts, keep a reference to it, and put the BindableEvent itself in the global, not its Event

</details>
<details>
<summary>passes the Actor</summary>

**Expected:** the event fires for an Actor that gets a new Luau state, and the first value is an Instance of the class Actor

**How to fix:** Fire the event for each new state, after your functions are in it. Push the Actor with pushInstance in the state of the listener. Do not pass the thread, the name or a raw pointer

</details>
<!-- checks:end -->

## See also

- [on_actor_state_created](on_actor_state_created.md): a similar signal on more executors
- [getactors](getactors.md): the Actors that exist already
